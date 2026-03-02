import Foundation

protocol MapRepository {
    func loadMapData(selection: TravelSelection) async throws -> MapData
}
