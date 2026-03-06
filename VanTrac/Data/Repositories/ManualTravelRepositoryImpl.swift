import Foundation

struct ManualTravelRepositoryImpl: ManualTravelRepository {
    let api: MobileAPIClient

    func loadManualTravels() async throws -> [ManualTravel] {
        let response: ManualTravelsResponseDTO = try await api.request(Endpoints.manualTravels, method: "GET")

        return response.travels.compactMap { dto in
            guard
                let id = dto.id,
                let title = dto.title,
                let sourceDeviceId = dto.sourceDeviceId,
                let fromString = dto.from,
                let toString = dto.to,
                let fromDate = DateFormatting.parseServerDate(fromString),
                let toDate = DateFormatting.parseServerDate(toString)
            else {
                return nil
            }

            return ManualTravel(
                id: id,
                title: title,
                sourceDeviceId: sourceDeviceId,
                from: fromDate,
                to: toDate
            )
        }
    }

    func loadManualRoute(for travel: ManualTravel) async throws -> [RoutePoint] {
        let body = ManualRouteRequestDTO(
            deviceId: travel.sourceDeviceId,
            from: DateFormatting.encodeServerDate(travel.from),
            to: DateFormatting.encodeServerDate(travel.to)
        )

        let response: ManualRouteResponseDTO = try await api.request(Endpoints.manualRoute, method: "POST", body: body)

        return response.points.compactMap { dto in
            guard let latitude = dto.latitude, let longitude = dto.longitude else {
                return nil
            }
            let timestamp = dto.timestamp.flatMap(DateFormatting.parseServerDate)
            return RoutePoint(latitude: latitude, longitude: longitude, timestamp: timestamp)
        }
    }
}
