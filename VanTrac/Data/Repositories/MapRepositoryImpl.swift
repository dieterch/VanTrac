import Foundation

struct MapRepositoryImpl: MapRepository {
    let api: ApiClient
    let cacheStore: TravelCacheStore

    func loadMapData(selection: TravelSelection) async throws -> MapData {
        do {
            let body = PlotMapsRequestDTO(
                deviceId: selection.deviceId,
                from: DateFormatting.encodeServerDate(selection.from),
                to: DateFormatting.encodeServerDate(selection.to),
                selectedTravelIds: selection.selectedTravelIds
            )

            let response: PlotMapsResponseDTO = try await api.request(Endpoints.plotMaps, method: "POST", body: body)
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

            let fresh = mapFromResponse(
                response,
                manualPOIs: manualPOIs,
                selection: selection,
                debugWarnings: debugWarnings,
                usedCache: false
            )
            await cacheStore.save(mapData: fresh, key: selection.cacheKey)
            return fresh
        } catch {
            if shouldFallbackToCache(for: error),
               let cached = await cacheStore.load(key: selection.cacheKey),
               !cached.isExpired {
                return MapData(
                    baseRoutePoints: cached.mapData.baseRoutePoints,
                    sideTrips: cached.mapData.sideTrips,
                    pois: cached.mapData.pois,
                    markerLocations: cached.mapData.markerLocations,
                    manualMarkerLocations: cached.mapData.manualMarkerLocations,
                    debugWarnings: cached.mapData.debugWarnings,
                    totalDistanceMeters: cached.mapData.totalDistanceMeters,
                    usedCache: true
                )
            }
            throw error
        }
    }

    func loadWordPressPosts(markerKey: String) async throws -> [WordPressPost] {
        let endpoint = Endpoints.wordpressPosts(key: markerKey)
        let response: WordPressPostsResponseDTO
        do {
            response = try await api.request(endpoint, method: "GET")
        } catch let apiError as ApiClient.ApiError {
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

        if let apiError = error as? ApiClient.ApiError {
            switch apiError {
            case .invalidResponse, .statusCode, .transport:
                return true
            case .unauthorized, .authenticationRequired, .invalidURL, .decodingFailed:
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

        let filteredManualPOIs = manualPOIs.filter { poi in
            isManualPOIRelevantToSelection(poi, selection: selection)
        }

        let manualMarkerLocations: [MapMarker] = filteredManualPOIs.compactMap { poi in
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

        return MapData(
            baseRoutePoints: baseRoutePoints,
            sideTrips: sideTrips,
            pois: pois,
            markerLocations: markerLocations,
            manualMarkerLocations: manualMarkerLocations,
            debugWarnings: debugWarnings,
            totalDistanceMeters: response.totalDistanceMeters ?? 0,
            usedCache: usedCache
        )
    }

    private func isManualPOIRelevantToSelection(_ poi: ManualPOIDTO, selection: TravelSelection) -> Bool {
        if let deviceId = poi.deviceId, deviceId != selection.deviceId {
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
