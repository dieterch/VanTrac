import Foundation

struct CachedTravelSnapshot: Hashable {
    let cacheKey: String
    let mapData: MapData
    let fetchedAt: Date

    var isExpired: Bool {
        fetchedAt < Date().addingTimeInterval(-7 * 24 * 60 * 60)
    }
}
