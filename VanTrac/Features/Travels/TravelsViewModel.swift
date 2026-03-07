import Foundation
import Combine
import os

@MainActor
final class TravelsViewModel: ObservableObject {
    @Published var travels: [Travel] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published private(set) var selectedTravelIDs: Set<String> = []

    private let repository: TravelRepository
    private let userDefaults: UserDefaults
    private let logger = Logger(subsystem: "VanTrac", category: "Travels")
    private static let persistedSelectionKey = "TRAVELS_PERSISTED_SELECTED_IDS"
    private static let persistedDeviceIDKey = "TRAVELS_PERSISTED_DEVICE_ID"

    init(repository: TravelRepository, userDefaults: UserDefaults = .standard) {
        self.repository = repository
        self.userDefaults = userDefaults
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
        return nil
    }

    var canShowMap: Bool {
        makeSelection() != nil
    }

    func load() async {
        let defaultDeviceID = await resolveDefaultDeviceIDFromSettingsOrFallback()
        guard let defaultDeviceID else {
            let message = "Missing TRAVELS_DEFAULT_DEVICE_ID. Set it in Launch Environment or in Config/{Debug,Release}.xcconfig."
            logger.error("Travel load configuration error: \(message, privacy: .public)")
            errorMessage = message
            travels = []
            return
        }

        isLoading = true
        defer { isLoading = false }

        let toDate = Date()
        let fromDate: Date
        if let configuredStart = AppConfig.defaultTravelStartDate {
            fromDate = configuredStart
        } else {
            fromDate = Calendar.current.date(byAdding: .day, value: -AppConfig.defaultTravelDaysBack, to: toDate) ?? toDate
        }

        let filter = TravelFilter(deviceId: defaultDeviceID, from: fromDate, to: toDate)

        do {
            travels = try await repository.loadTravels(filter: filter)
            persistDefaultDeviceID(defaultDeviceID)
            let validIDs = Set(travels.map(\.id))
            let persistedIDs = loadPersistedSelectedTravelIDs()
            selectedTravelIDs = persistedIDs.intersection(validIDs)
            persistSelectedTravelIDs()
            errorMessage = nil
        } catch {
            let message = error.localizedDescription
            logger.error("Travel load failed: \(message, privacy: .public)")
            errorMessage = message
        }
    }

    func toggleAllSelection() {
        if isAllSelected {
            selectedTravelIDs = []
        } else {
            selectedTravelIDs = Set(travels.map(\.id))
        }
        persistSelectedTravelIDs()
    }

    func toggleSelection(for travel: Travel) {
        if selectedTravelIDs.contains(travel.id) {
            selectedTravelIDs.remove(travel.id)
        } else {
            selectedTravelIDs.insert(travel.id)
        }
        persistSelectedTravelIDs()
    }

    func isSelected(_ travel: Travel) -> Bool {
        selectedTravelIDs.contains(travel.id)
    }

    func makeSelection() -> TravelSelection? {
        let selected = selectedTravels
        guard !selected.isEmpty else {
            return nil
        }

        guard let deviceID = selected.map(\.deviceId).first else {
            return nil
        }

        guard
            let from = selected.map(\.from).min(),
            let to = selected.map(\.to).max()
        else {
            return nil
        }

        let ids = selected.map(\.id).sorted()
        let selectedTravelDescriptors = selected.map {
            TravelSelection.SelectedTravel(
                id: $0.id,
                source: $0.source,
                deviceId: $0.deviceId,
                from: $0.from,
                to: $0.to
            )
        }
        return TravelSelection(
            deviceId: deviceID,
            from: from,
            to: to,
            selectedTravelIds: ids,
            selectedTravels: selectedTravelDescriptors
        )
    }

    private var selectedTravels: [Travel] {
        travels.filter { selectedTravelIDs.contains($0.id) }
    }

    private func loadPersistedSelectedTravelIDs() -> Set<String> {
        let ids = userDefaults.stringArray(forKey: Self.persistedSelectionKey) ?? []
        return Set(ids)
    }

    private func persistSelectedTravelIDs() {
        userDefaults.set(Array(selectedTravelIDs).sorted(), forKey: Self.persistedSelectionKey)
    }

    private func resolvedDefaultDeviceID() -> Int? {
        if let configured = AppConfig.defaultTravelDeviceID {
            return configured
        }
        let persisted = userDefaults.integer(forKey: Self.persistedDeviceIDKey)
        return persisted > 0 ? persisted : nil
    }

    private func resolveDefaultDeviceIDFromSettingsOrFallback() async -> Int? {
        do {
            if let settingsDeviceID = try await repository.loadDefaultTravelDeviceID(), settingsDeviceID > 0 {
                persistDefaultDeviceID(settingsDeviceID)
                return settingsDeviceID
            }
        } catch {
            logger.error("Settings fetch for default device failed: \(error.localizedDescription, privacy: .public)")
        }
        return resolvedDefaultDeviceID()
    }

    private func persistDefaultDeviceID(_ deviceID: Int) {
        guard deviceID > 0 else { return }
        userDefaults.set(deviceID, forKey: Self.persistedDeviceIDKey)
    }
}
