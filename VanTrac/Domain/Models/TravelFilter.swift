import Foundation

struct TravelFilter: Hashable {
    let deviceId: Int?
    let from: Date?
    let to: Date?

    static let all = TravelFilter(deviceId: nil, from: nil, to: nil)
}
