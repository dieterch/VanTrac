import Foundation
import Combine
import os

@MainActor
final class MapViewModel: ObservableObject {
    @Published var mapData: MapData = .empty
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var markerMessage: String?

    private let repository: MapRepository
    private let logger = Logger(subsystem: "VanTrac", category: "Map")
    private var markerMessageTask: Task<Void, Never>?

    init(repository: MapRepository) {
        self.repository = repository
    }

    deinit {
        markerMessageTask?.cancel()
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

    func didTapMarker(_ marker: MapMarker, openURL: @escaping (URL) -> Void) async {
        let markerKey = resolveMarkerKey(for: marker)
        let endpoint = Endpoints.wordpressPosts(key: markerKey)
        logger.debug(
            "Marker tapped id=\(marker.id, privacy: .public) title=\(marker.title, privacy: .public) key=\(markerKey, privacy: .public) endpoint=\(endpoint, privacy: .public)"
        )

        do {
            let posts = try await repository.loadWordPressPosts(markerKey: markerKey)
            logger.debug("WordPress posts loaded key=\(markerKey, privacy: .public) count=\(posts.count, privacy: .public)")

            guard let first = posts.first, let url = URL(string: first.link) else {
                showMarkerMessage("Noch keine Reiseberichte für diesen Ort")
                return
            }

            logger.debug("Opening URL=\(url.absoluteString, privacy: .public)")
            openURL(url)
        } catch {
            logger.error("WordPress fetch failed key=\(markerKey, privacy: .public) error=\(error.localizedDescription, privacy: .public)")
            showMarkerMessage("Reiseberichte konnten nicht geladen werden")
        }
    }

    func resolveMarkerKey(for marker: MapMarker) -> String {
        let trimmedKey = marker.key.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty {
            return trimmedKey
        }

        let latPrefix = String(String(marker.lat).prefix(7))
        let lngPrefix = String(String(marker.lng).prefix(7))
        let raw = "marker\(latPrefix)\(lngPrefix)"
        return raw
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: "-", with: "M")
    }

    private func showMarkerMessage(_ message: String) {
        markerMessageTask?.cancel()
        markerMessage = message
        markerMessageTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            markerMessage = nil
        }
    }
}
