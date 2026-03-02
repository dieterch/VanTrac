import Foundation
import Combine

@MainActor
final class MapViewModel: ObservableObject {
    @Published var mapData: MapData = .empty
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let repository: MapRepository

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
            errorMessage = error.localizedDescription
        }
    }
}
