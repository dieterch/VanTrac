import Foundation
import Combine
import os

@MainActor
final class MapViewModel: ObservableObject {
    @Published var mapData: MapData = .empty
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let repository: MapRepository
    private let logger = Logger(subsystem: "VanTrac", category: "Map")

    init(repository: MapRepository) {
        self.repository = repository
    }

    func load(selection: TravelSelection) async {
        isLoading = true
        defer { isLoading = false }

        do {
            mapData = try await repository.loadMapData(selection: selection)
            errorMessage = nil
        } catch {
            let message = error.localizedDescription
            logger.error("Map load failed: \(message, privacy: .public)")
            errorMessage = message
        }
    }
}
