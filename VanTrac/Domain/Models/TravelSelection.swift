import Foundation

struct TravelSelection: Hashable {
    struct SelectedTravel: Hashable {
        let id: String
        let source: String
        let deviceId: Int
        let from: Date
        let to: Date
    }

    let deviceId: Int
    let from: Date
    let to: Date
    let selectedTravelIds: [String]
    let selectedTravels: [SelectedTravel]

    init(
        deviceId: Int,
        from: Date,
        to: Date,
        selectedTravelIds: [String],
        selectedTravels: [SelectedTravel] = []
    ) {
        self.deviceId = deviceId
        self.from = from
        self.to = to
        self.selectedTravelIds = selectedTravelIds
        self.selectedTravels = selectedTravels
    }

    var cacheKey: String {
        let sortedIDs = selectedTravelIds.sorted().joined(separator: ",")
        let sortedSourceFlags = selectedTravels
            .map { "\($0.id):\($0.source)" }
            .sorted()
            .joined(separator: ",")
        return "\(deviceId)|\(DateFormatting.encodeServerDate(from))|\(DateFormatting.encodeServerDate(to))|\(sortedIDs)|\(sortedSourceFlags)"
    }
}
