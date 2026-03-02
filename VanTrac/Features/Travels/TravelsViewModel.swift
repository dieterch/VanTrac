import Foundation
import Combine

@MainActor
final class TravelsViewModel: ObservableObject {
    @Published var travels: [Travel] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let repository: TravelRepository

    init(repository: TravelRepository) {
        self.repository = repository
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            travels = try await repository.loadTravels(deviceId: nil, from: nil, to: nil)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
