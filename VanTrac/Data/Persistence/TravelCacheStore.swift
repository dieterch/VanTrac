import Foundation

final class TravelCacheStore {
    private var storage: [String: CachedTravelSnapshot] = [:]

    func save(mapData: MapData, key: String) {
        storage[key] = CachedTravelSnapshot(cacheKey: key, mapData: mapData, fetchedAt: Date())
    }

    func load(key: String) -> CachedTravelSnapshot? {
        storage[key]
    }
}
