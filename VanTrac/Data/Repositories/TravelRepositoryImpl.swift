import Foundation

struct TravelRepositoryImpl: TravelRepository {
    let api: ApiClient

    func loadTravels(deviceId: Int?, from: Date?, to: Date?) async throws -> [Travel] {
        let formatter = ISO8601DateFormatter()
        let body = TravelsRequestDTO(
            deviceId: deviceId,
            from: from.map { formatter.string(from: $0) },
            to: to.map { formatter.string(from: $0) }
        )

        let response: TravelsResponseDTO = try await api.request(Endpoints.travels, method: "POST", body: body)
        return (response.travels ?? []).compactMap { dto in
            guard
                let id = dto.id,
                let title = dto.title,
                let repoDeviceId = dto.deviceId,
                let fromString = dto.from,
                let toString = dto.to,
                let fromDate = formatter.date(from: fromString),
                let toDate = formatter.date(from: toString)
            else {
                return nil
            }

            return Travel(
                id: id,
                title: title,
                deviceId: repoDeviceId,
                from: fromDate,
                to: toDate
            )
        }
    }
}
