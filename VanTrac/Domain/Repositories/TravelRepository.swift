import Foundation

protocol TravelRepository {
    func loadTravels(deviceId: Int?, from: Date?, to: Date?) async throws -> [Travel]
}
