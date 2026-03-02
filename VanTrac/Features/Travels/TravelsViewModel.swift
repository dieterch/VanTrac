import Foundation
import Combine

@MainActor
final class TravelsViewModel: ObservableObject {
    @Published var travels: [Travel] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var selectedTravelIDs: Set<String> = []

    private let repository: TravelRepository

    init(repository: TravelRepository) {
        self.repository = repository
    }

    var selectedCount: Int {
        selectedTravelIDs.count
    }

    var isAllSelected: Bool {
        !travels.isEmpty && selectedTravelIDs == Set(travels.map(\.id))
    }

    var selectionValidationMessage: String? {
        guard !selectedTravelIDs.isEmpty else {
            return nil
        }

        let deviceIDs = Set(selectedTravels.map(\.deviceId))
        if deviceIDs.count > 1 {
            return "Select travels from one device to open the map."
        }

        return nil
    }

    var canShowMap: Bool {
        makeSelection() != nil
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }

        do {
            travels = try await repository.loadTravels(filter: .all)
            let validIDs = Set(travels.map(\.id))
            selectedTravelIDs = selectedTravelIDs.intersection(validIDs)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func toggleAllSelection() {
        if isAllSelected {
            selectedTravelIDs = []
        } else {
            selectedTravelIDs = Set(travels.map(\.id))
        }
    }

    func toggleSelection(for travel: Travel) {
        if selectedTravelIDs.contains(travel.id) {
            selectedTravelIDs.remove(travel.id)
        } else {
            selectedTravelIDs.insert(travel.id)
        }
    }

    func isSelected(_ travel: Travel) -> Bool {
        selectedTravelIDs.contains(travel.id)
    }

    func makeSelection() -> TravelSelection? {
        let selected = selectedTravels
        guard !selected.isEmpty else {
            return nil
        }

        let deviceIDs = Set(selected.map(\.deviceId))
        guard deviceIDs.count == 1, let deviceID = deviceIDs.first else {
            return nil
        }

        guard
            let from = selected.map(\.from).min(),
            let to = selected.map(\.to).max()
        else {
            return nil
        }

        let ids = selected.map(\.id).sorted()
        return TravelSelection(deviceId: deviceID, from: from, to: to, selectedTravelIds: ids)
    }

    private var selectedTravels: [Travel] {
        travels.filter { selectedTravelIDs.contains($0.id) }
    }
}
