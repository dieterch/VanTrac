import Foundation

protocol ManualTravelRepository {
    func loadManualTravels() async throws -> [ManualTravel]
    func loadManualRoute(for travel: ManualTravel) async throws -> [RoutePoint]
}
