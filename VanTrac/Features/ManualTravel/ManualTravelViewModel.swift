import Foundation
import Combine
import os

@MainActor
final class ManualTravelViewModel: ObservableObject {
    struct LoadedRoute: Identifiable {
        let id: String
        let title: String
        let points: [RoutePoint]
    }

    @Published var manualTravels: [ManualTravel] = []
    @Published var isLoading = false
    @Published var isLoadingRoute = false
    @Published var errorMessage: String?
    @Published var loadedRoute: LoadedRoute?

    private let repository: ManualTravelRepository
    private let logger = Logger(subsystem: "VanTrac", category: "ManualTravel")

    init(repository: ManualTravelRepository) {
        self.repository = repository
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            manualTravels = try await repository.loadManualTravels()
            errorMessage = nil
        } catch {
            let message = error.localizedDescription
            logger.error("Manual travel list load failed: \(message, privacy: .public)")
            errorMessage = message
        }
    }

    func loadRoute(for travel: ManualTravel) async {
        isLoadingRoute = true
        defer { isLoadingRoute = false }

        do {
            let points = try await repository.loadManualRoute(for: travel)
            loadedRoute = LoadedRoute(id: travel.id, title: travel.title, points: points)
            errorMessage = nil
        } catch {
            let message = error.localizedDescription
            logger.error("Manual route load failed: \(message, privacy: .public)")
            errorMessage = message
        }
    }
}
