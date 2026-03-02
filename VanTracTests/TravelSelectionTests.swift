import Foundation
import Testing
@testable import VanTrac

@Suite("TravelSelection")
struct TravelSelectionTests {
    @Test("cacheKey sorts selected travel IDs")
    func cacheKeySorting() {
        let from = Date(timeIntervalSince1970: 1_000)
        let to = Date(timeIntervalSince1970: 2_000)

        let a = TravelSelection(deviceId: 4, from: from, to: to, selectedTravelIds: ["b", "a"])
        let b = TravelSelection(deviceId: 4, from: from, to: to, selectedTravelIds: ["a", "b"])

        #expect(a.cacheKey == b.cacheKey)
    }

    @Test("CachedTravelSnapshot expiry respects 7-day TTL")
    func snapshotTTL() {
        let oldDate = Date().addingTimeInterval(-(8 * 24 * 60 * 60))
        let freshDate = Date().addingTimeInterval(-(2 * 24 * 60 * 60))

        let mapData = MapData.empty
        let expired = CachedTravelSnapshot(cacheKey: "k1", mapData: mapData, fetchedAt: oldDate)
        let fresh = CachedTravelSnapshot(cacheKey: "k2", mapData: mapData, fetchedAt: freshDate)

        #expect(expired.isExpired)
        #expect(fresh.isExpired == false)
    }
}
