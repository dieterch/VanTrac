import Foundation
import Testing
@testable import VanTrac

@Suite("MapViewModel")
struct MapViewModelTests {
    final class MockMapRepository: MapRepository {
        var mapData: MapData = .empty
        var postsResult: Result<[WordPressPost], Error> = .success([])
        private(set) var requestedMarkerKey: String?

        func loadMapData(selection: TravelSelection) async throws -> MapData {
            mapData
        }

        func loadWordPressPosts(markerKey: String) async throws -> [WordPressPost] {
            requestedMarkerKey = markerKey
            return try postsResult.get()
        }
    }

    enum TestError: Error {
        case failed
    }

    @MainActor
    @Test("key present -> API called with that key")
    func markerTapUsesProvidedKey() async {
        let repository = MockMapRepository()
        repository.postsResult = .success([])
        let viewModel = MapViewModel(repository: repository)
        let marker = MapMarker(id: "1", key: "my-key", title: "A", lat: 36.0417, lng: -5.6303)

        await viewModel.didTapMarker(marker) { _ in }

        #expect(repository.requestedMarkerKey == "my-key")
    }

    @MainActor
    @Test("key missing -> fallback key matches web format")
    func markerTapBuildsFallbackKey() async {
        let repository = MockMapRepository()
        repository.postsResult = .success([])
        let viewModel = MapViewModel(repository: repository)
        let marker = MapMarker(id: "1", key: "", title: "A", lat: 36.0417, lng: -5.6303)

        await viewModel.didTapMarker(marker) { _ in }

        #expect(repository.requestedMarkerKey == "marker360417M56303")
    }

    @MainActor
    @Test("posts response with link -> open URL path triggered")
    func markerTapOpensFirstPostURL() async {
        let repository = MockMapRepository()
        repository.postsResult = .success([WordPressPost(link: "https://example.com/post")])
        let viewModel = MapViewModel(repository: repository)
        let marker = MapMarker(id: "1", key: "my-key", title: "A", lat: 36.0417, lng: -5.6303)
        var openedURL: URL?

        await viewModel.didTapMarker(marker) { url in
            openedURL = url
        }

        #expect(openedURL?.absoluteString == "https://example.com/post")
    }

    @MainActor
    @Test("empty posts -> no open, friendly message shown")
    func markerTapWithEmptyPostsShowsFriendlyMessage() async {
        let repository = MockMapRepository()
        repository.postsResult = .success([])
        let viewModel = MapViewModel(repository: repository)
        let marker = MapMarker(id: "1", key: "my-key", title: "A", lat: 36.0417, lng: -5.6303)
        var openedURL: URL?

        await viewModel.didTapMarker(marker) { url in
            openedURL = url
        }

        #expect(openedURL == nil)
        #expect(viewModel.markerMessage == "Noch keine Reiseberichte für diesen Ort")
    }

    @MainActor
    @Test("request failure -> no open, friendly error shown")
    func markerTapFailureShowsFriendlyError() async {
        let repository = MockMapRepository()
        repository.postsResult = .failure(TestError.failed)
        let viewModel = MapViewModel(repository: repository)
        let marker = MapMarker(id: "1", key: "my-key", title: "A", lat: 36.0417, lng: -5.6303)
        var openedURL: URL?

        await viewModel.didTapMarker(marker) { url in
            openedURL = url
        }

        #expect(openedURL == nil)
        #expect(viewModel.markerMessage == "Reiseberichte konnten nicht geladen werden")
    }
}
