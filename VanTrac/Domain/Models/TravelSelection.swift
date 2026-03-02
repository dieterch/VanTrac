import Foundation

struct TravelSelection: Hashable {
    let deviceId: Int
    let from: Date
    let to: Date
    let selectedTravelIds: [String]

    var cacheKey: String {
        let formatter = ISO8601DateFormatter()
        let sortedIds = selectedTravelIds.sorted().joined(separator: ",")
        return "\(deviceId)|\(formatter.string(from: from))|\(formatter.string(from: to))|\(sortedIds)"
    }
}
