import Foundation

protocol TravelRepository {
    func loadTravels(filter: TravelFilter) async throws -> [Travel]
    func loadDefaultTravelDeviceID() async throws -> Int?
}
