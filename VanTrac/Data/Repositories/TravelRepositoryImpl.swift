import Foundation

struct TravelRepositoryImpl: TravelRepository {
    let api: MobileAPIClient

    func loadDefaultTravelDeviceID() async throws -> Int? {
        let response: SettingsResponseDTO = try await api.request(Endpoints.settingsPublic, method: "GET")
        return response.defaultDeviceId
    }

    func loadTravels(filter: TravelFilter) async throws -> [Travel] {
        let body = TravelsRequestDTO(
            deviceId: filter.deviceId,
            from: filter.from.map(DateFormatting.encodeServerDate),
            to: filter.to.map(DateFormatting.encodeServerDate)
        )

        let response: TravelsResponseDTO = try await api.request(Endpoints.travels, method: "POST", body: body)
        return response.travels.compactMap { dto -> Travel? in
            guard
                let id = dto.id,
                let title = dto.title,
                let repoDeviceId = dto.deviceId,
                let fromString = dto.from,
                let toString = dto.to,
                let fromDate = DateFormatting.parseServerDate(fromString),
                let toDate = DateFormatting.parseServerDate(toString)
            else {
                return nil
            }

            return Travel(
                id: id,
                title: title,
                source: dto.source ?? "auto",
                deviceId: repoDeviceId,
                from: fromDate,
                to: toDate,
                distanceMeters: dto.distanceMeters
            )
        }
    }
}
