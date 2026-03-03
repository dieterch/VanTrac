import Foundation

protocol MapRepository {
    func loadMapData(selection: TravelSelection) async throws -> MapData
    func loadWordPressPosts(markerKey: String) async throws -> [WordPressPost]
}
