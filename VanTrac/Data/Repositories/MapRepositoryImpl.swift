import Foundation

struct MapRepositoryImpl: MapRepository {
    let api: MobileAPIClient
    let cacheStore: TravelCacheStore

    func loadMapData(selection: TravelSelection) async throws -> MapData {
        var manualPOIs: [ManualPOIDTO] = []
        var debugWarnings: [String] = []

        do {
            let manualPOIResponse: ManualPOIsResponseDTO = try await api.request(Endpoints.manualPOIs, method: "GET")
            manualPOIs = manualPOIResponse.pois
        } catch {
            #if DEBUG
            debugWarnings.append("Manual POIs could not be loaded: \(error.localizedDescription)")
            #endif
        }

        let automaticSelections = resolveAutomaticSelections(from: selection)
        let manualSelections = resolveManualSelections(from: selection)

        var combinedBaseRoutePoints: [RoutePoint] = []
        var combinedTravelRouteGroups: [[RoutePoint]] = []
        var combinedSideTrips: [SideTrip] = []
        var combinedPOIs: [POI] = []
        var combinedMarkerLocations: [MapMarker] = []
        var combinedTotalDistanceMeters: Double = 0

        if !automaticSelections.isEmpty {
            let autoMapData = await loadAutomaticMapDataPerTravel(
                selection: selection,
                automaticSelections: automaticSelections,
                debugWarnings: &debugWarnings
            )
            combinedBaseRoutePoints += autoMapData.baseRoutePoints
            combinedTravelRouteGroups += autoMapData.travelRouteGroups
            combinedSideTrips += autoMapData.sideTrips
            combinedPOIs += autoMapData.pois
            combinedMarkerLocations += autoMapData.markerLocations
            combinedTotalDistanceMeters += autoMapData.totalDistanceMeters
        }

        if !manualSelections.isEmpty {
            let manualMapData = await loadManualMapDataPerTravel(
                selection: selection,
                manualSelections: manualSelections,
                debugWarnings: &debugWarnings
            )
            combinedBaseRoutePoints += manualMapData.baseRoutePoints
            combinedTravelRouteGroups += manualMapData.travelRouteGroups
            combinedSideTrips += manualMapData.sideTrips
            combinedPOIs += manualMapData.pois
            combinedMarkerLocations += manualMapData.markerLocations
            combinedTotalDistanceMeters += manualMapData.totalDistanceMeters
        }

        let fresh = MapData(
            baseRoutePoints: deduplicated(combinedBaseRoutePoints),
            travelRouteGroups: combinedTravelRouteGroups.filter { !$0.isEmpty },
            sideTrips: deduplicatedSideTrips(combinedSideTrips),
            pois: deduplicatedPOIs(combinedPOIs),
            markerLocations: deduplicatedMarkers(combinedMarkerLocations),
            manualMarkerLocations: manualMarkerLocations(from: manualPOIs, selection: selection),
            debugWarnings: debugWarnings,
            totalDistanceMeters: combinedTotalDistanceMeters,
            usedCache: false
        )
        await cacheStore.save(mapData: fresh, key: selection.cacheKey)
        return fresh
    }

    private func requestPlotMaps(
        deviceId: Int,
        from: Date,
        to: Date,
        travelIDs: [String],
        travelSource: String? = nil,
        travelId: String? = nil
    ) async throws -> PlotMapsResponseDTO {
        let body = PlotMapsRequestDTO(
            deviceId: deviceId,
            from: DateFormatting.encodeServerDate(from),
            to: DateFormatting.encodeServerDate(to),
            selectedTravelIds: travelIDs,
            travelSource: travelSource,
            travelId: travelId
        )
        return try await api.request(Endpoints.plotMaps, method: "POST", body: body)
    }

    private func resolveAutomaticSelections(from selection: TravelSelection) -> [TravelSelection.SelectedTravel] {
        if selection.selectedTravels.isEmpty {
            return selection.selectedTravelIds.map {
                TravelSelection.SelectedTravel(
                    id: $0,
                    source: "auto",
                    deviceId: selection.deviceId,
                    from: selection.from,
                    to: selection.to
                )
            }
        }

        return selection.selectedTravels
            .filter { !$0.source.lowercased().contains("manual") }
    }

    private func resolveManualSelections(from selection: TravelSelection) -> [TravelSelection.SelectedTravel] {
        selection.selectedTravels.filter { $0.source.lowercased().contains("manual") }
    }

    private func loadManualMapDataPerTravel(
        selection: TravelSelection,
        manualSelections: [TravelSelection.SelectedTravel],
        debugWarnings: inout [String]
    ) async -> MapData {
        var allBaseRoutePoints: [RoutePoint] = []
        var travelRouteGroups: [[RoutePoint]] = []
        var allSideTrips: [SideTrip] = []
        var allPOIs: [POI] = []
        var allMarkerLocations: [MapMarker] = []
        var totalDistanceMeters: Double = 0

        for travel in manualSelections {
            do {
                let response = try await requestPlotMaps(
                    deviceId: travel.deviceId,
                    from: travel.from,
                    to: travel.to,
                    travelIDs: [travel.id],
                    travelSource: "manual",
                    travelId: travel.id
                )
                let partial = mapFromResponse(
                    response,
                    manualPOIs: [],
                    selection: selection,
                    debugWarnings: [],
                    usedCache: false
                )
                allBaseRoutePoints += partial.baseRoutePoints
                travelRouteGroups += partial.travelRouteGroups
                allSideTrips += partial.sideTrips
                allPOIs += partial.pois
                allMarkerLocations += partial.markerLocations
                totalDistanceMeters += partial.totalDistanceMeters
            } catch {
                #if DEBUG
                debugWarnings.append("plotmaps failed for manual travel \(travel.id): \(error.localizedDescription)")
                #endif
                continue
            }
        }

        return MapData(
            baseRoutePoints: deduplicated(allBaseRoutePoints),
            travelRouteGroups: travelRouteGroups.filter { !$0.isEmpty },
            sideTrips: deduplicatedSideTrips(allSideTrips),
            pois: deduplicatedPOIs(allPOIs),
            markerLocations: deduplicatedMarkers(allMarkerLocations),
            manualMarkerLocations: [],
            totalDistanceMeters: totalDistanceMeters,
            usedCache: false
        )
    }

    private func loadAutomaticMapDataPerTravel(
        selection: TravelSelection,
        automaticSelections: [TravelSelection.SelectedTravel],
        debugWarnings: inout [String]
    ) async -> MapData {
        var allBaseRoutePoints: [RoutePoint] = []
        var travelRouteGroups: [[RoutePoint]] = []
        var allSideTrips: [SideTrip] = []
        var allPOIs: [POI] = []
        var allMarkerLocations: [MapMarker] = []
        var totalDistanceMeters: Double = 0

        for travel in automaticSelections {
            do {
                let response = try await requestPlotMaps(
                    deviceId: travel.deviceId,
                    from: travel.from,
                    to: travel.to,
                    travelIDs: [travel.id]
                )
                let partial = mapFromResponse(
                    response,
                    manualPOIs: [],
                    selection: selection,
                    debugWarnings: [],
                    usedCache: false
                )
                allBaseRoutePoints += partial.baseRoutePoints
                travelRouteGroups += partial.travelRouteGroups
                allSideTrips += partial.sideTrips
                allPOIs += partial.pois
                allMarkerLocations += partial.markerLocations
                totalDistanceMeters += partial.totalDistanceMeters
            } catch {
                #if DEBUG
                debugWarnings.append("plotmaps failed for travel \(travel.id): \(error.localizedDescription)")
                #endif
                continue
            }
        }

        return MapData(
            baseRoutePoints: deduplicated(allBaseRoutePoints),
            travelRouteGroups: travelRouteGroups.filter { !$0.isEmpty },
            sideTrips: deduplicatedSideTrips(allSideTrips),
            pois: deduplicatedPOIs(allPOIs),
            markerLocations: deduplicatedMarkers(allMarkerLocations),
            manualMarkerLocations: [],
            totalDistanceMeters: totalDistanceMeters,
            usedCache: false
        )
    }

    func loadWordPressPosts(markerKey: String) async throws -> [WordPressPost] {
        let endpoint = Endpoints.wordpressPosts(key: markerKey)
        let response: WordPressPostsResponseDTO
        do {
            response = try await api.request(endpoint, method: "GET")
        } catch let apiError as MobileAPIClient.ApiError {
            if case .statusCode(let code, _, _) = apiError, code == 404 {
                return []
            }
            throw apiError
        }
        return response.posts.compactMap { dto in
            guard let link = dto.link?.trimmingCharacters(in: .whitespacesAndNewlines), !link.isEmpty else {
                return nil
            }
            let title = dto.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            return WordPressPost(link: link, title: title)
        }
    }

    private func shouldFallbackToCache(for error: Error) -> Bool {
        if error is URLError {
            return true
        }

        if let apiError = error as? MobileAPIClient.ApiError {
            switch apiError {
            case .invalidResponse, .statusCode, .transport:
                return true
            case .unauthorized, .invalidURL, .decodingFailed:
                return false
            }
        }

        return false
    }

    private func mapFromResponse(
        _ response: PlotMapsResponseDTO,
        manualPOIs: [ManualPOIDTO],
        selection: TravelSelection,
        debugWarnings: [String],
        usedCache: Bool
    ) -> MapData {
        let baseRoutePoints: [RoutePoint] = (response.baseRoutePoints ?? []).compactMap { point in
            guard let latitude = point.latitude, let longitude = point.longitude else {
                return nil
            }
            let timestamp = point.timestamp.flatMap(DateFormatting.parseServerDate)
            return RoutePoint(latitude: latitude, longitude: longitude, timestamp: timestamp)
        }

        let sideTrips: [SideTrip] = (response.sideTrips ?? []).compactMap { trip -> SideTrip? in
            guard let id = trip.id else {
                return nil
            }
            let points: [RoutePoint] = (trip.points ?? []).compactMap { point -> RoutePoint? in
                guard let latitude = point.latitude, let longitude = point.longitude else {
                    return nil
                }
                let timestamp = point.timestamp.flatMap(DateFormatting.parseServerDate)
                return RoutePoint(latitude: latitude, longitude: longitude, timestamp: timestamp)
            }
            return SideTrip(id: id, points: points)
        }

        let pois: [POI] = (response.pois ?? []).compactMap { poi in
            guard
                let id = poi.id,
                let title = poi.title,
                let latitude = poi.latitude,
                let longitude = poi.longitude
            else {
                return nil
            }

            return POI(id: id, title: title, latitude: latitude, longitude: longitude)
        }

        let markerLocations: [MapMarker] = (response.markerLocations ?? []).compactMap { location in
            guard let latitude = location.latitude, let longitude = location.longitude else {
                return nil
            }

            let resolvedID = location.id ?? "\(latitude),\(longitude)"
            let resolvedKey = location.key?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let resolvedTitle = location.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            let title = (resolvedTitle?.isEmpty == false) ? (resolvedTitle ?? "Marker") : "Marker"

            return MapMarker(
                id: resolvedID,
                key: resolvedKey,
                title: title,
                lat: latitude,
                lng: longitude
            )
        }

        let manualMarkerLocations = manualMarkerLocations(from: manualPOIs, selection: selection)

        return MapData(
            baseRoutePoints: baseRoutePoints,
            travelRouteGroups: baseRoutePoints.isEmpty ? [] : [baseRoutePoints],
            sideTrips: sideTrips,
            pois: pois,
            markerLocations: markerLocations,
            manualMarkerLocations: manualMarkerLocations,
            debugWarnings: debugWarnings,
            totalDistanceMeters: response.totalDistanceMeters ?? 0,
            usedCache: usedCache
        )
    }

    private func manualMarkerLocations(from manualPOIs: [ManualPOIDTO], selection: TravelSelection) -> [MapMarker] {
        let filteredManualPOIs = manualPOIs.filter { poi in
            isManualPOIRelevantToSelection(poi, selection: selection)
        }

        return filteredManualPOIs.compactMap { poi in
            guard let latitude = poi.latitude, let longitude = poi.longitude else {
                return nil
            }

            let resolvedID = poi.id ?? poi.key ?? "\(latitude),\(longitude)"
            let resolvedKey = poi.key?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let trimmedTitle = poi.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            let trimmedAddress = poi.address?.trimmingCharacters(in: .whitespacesAndNewlines)
            let title = (trimmedTitle?.isEmpty == false ? trimmedTitle : trimmedAddress) ?? "Manual POI"

            return MapMarker(
                id: resolvedID,
                key: resolvedKey,
                title: title,
                lat: latitude,
                lng: longitude
            )
        }
    }

    private func deduplicated(_ points: [RoutePoint]) -> [RoutePoint] {
        var seen = Set<RoutePoint>()
        return points.filter { seen.insert($0).inserted }
    }

    private func deduplicatedSideTrips(_ sideTrips: [SideTrip]) -> [SideTrip] {
        var seen = Set<String>()
        return sideTrips.filter { seen.insert($0.id).inserted }
    }

    private func deduplicatedPOIs(_ pois: [POI]) -> [POI] {
        var seen = Set<String>()
        return pois.filter { seen.insert($0.id).inserted }
    }

    private func deduplicatedMarkers(_ markers: [MapMarker]) -> [MapMarker] {
        var seen = Set<String>()
        return markers.filter { seen.insert($0.id).inserted }
    }

    private func isManualPOIRelevantToSelection(_ poi: ManualPOIDTO, selection: TravelSelection) -> Bool {
        let selectedDeviceIDs: Set<Int>
        if selection.selectedTravels.isEmpty {
            selectedDeviceIDs = [selection.deviceId]
        } else {
            selectedDeviceIDs = Set(selection.selectedTravels.map(\.deviceId))
        }

        if let deviceId = poi.deviceId, !selectedDeviceIDs.contains(deviceId) {
            return false
        }

        guard let poiDate = resolveManualPOIDate(poi) else {
            return false
        }

        return poiDate >= selection.from && poiDate <= selection.to
    }

    private func resolveManualPOIDate(_ poi: ManualPOIDTO) -> Date? {
        if let timestamp = poi.timestamp,
           let parsed = DateFormatting.parseServerDate(timestamp) {
            return parsed
        }

        if let createdAt = poi.createdAt {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
            return formatter.date(from: createdAt)
        }

        return nil
    }
}

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0, !isEmpty else {
            return []
        }

        var chunks: [[Element]] = []
        var index = startIndex
        while index < endIndex {
            let nextIndex = self.index(index, offsetBy: size, limitedBy: endIndex) ?? endIndex
            chunks.append(Array(self[index..<nextIndex]))
            index = nextIndex
        }
        return chunks
    }
}
