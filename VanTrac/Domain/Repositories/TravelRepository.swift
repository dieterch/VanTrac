import Foundation

protocol TravelRepository {
    func loadTravels(filter: TravelFilter) async throws -> [Travel]
}
