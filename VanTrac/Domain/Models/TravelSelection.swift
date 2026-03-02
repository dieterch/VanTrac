import Foundation

struct TravelSelection: Hashable {
    let deviceId: Int
    let from: Date
    let to: Date
    let selectedTravelIds: [String]

    var cacheKey: String {
        let sortedIds = selectedTravelIds.sorted().joined(separator: ",")
        return "\(deviceId)|\(DateFormatting.encodeServerDate(from))|\(DateFormatting.encodeServerDate(to))|\(sortedIds)"
    }
}
