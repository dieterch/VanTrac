import Foundation
import Testing
@testable import VanTrac

@Suite("MapRepositoryImpl", .serialized)
struct MapRepositoryImplTests {
    @MainActor
    @Test("manual selected travel uses plotmaps with manual source and travel id")
    func manualTravelUsesPlotMapsManualPayload() async throws {
        let context = TestMapRepositoryContext()
        CapturingURLProtocol.setHandler { request in
            if request.url?.path == Endpoints.manualPOIs {
                return Self.response(status: 200, json: ["pois": []])
            }

            if request.url?.path == Endpoints.plotMaps {
                CapturingURLProtocol.recordBody(request.httpBody)
                return Self.response(
                    status: 200,
                    json: [
                        "baseRoutePoints": [
                            ["latitude": 45.1, "longitude": 13.6]
                        ],
                        "totalDistanceMeters": 123.0
                    ]
                )
            }

            if request.url?.path == Endpoints.manualRoute {
                Issue.record("Saved manual travel display must not call /api/manual-route")
            }

            return Self.response(status: 404, json: ["error": "not_found"])
        }

        let selection = TravelSelection(
            deviceId: 7,
            from: Date(timeIntervalSince1970: 1_777_000_000),
            to: Date(timeIntervalSince1970: 1_777_086_400),
            selectedTravelIds: ["manual-istra"],
            selectedTravels: [
                TravelSelection.SelectedTravel(
                    id: "manual-istra",
                    source: "manual",
                    deviceId: 7,
                    from: Date(timeIntervalSince1970: 1_777_000_000),
                    to: Date(timeIntervalSince1970: 1_777_086_400)
                )
            ]
        )

        let mapData = try await context.repository.loadMapData(selection: selection)
        let body = try #require(CapturingURLProtocol.recordedBodies.first)
        let payload = try Self.decodeJSONObject(body)

        #expect(mapData.baseRoutePoints.count == 1)
        #expect(payload["travelSource"] as? String == "manual")
        #expect(payload["travelId"] as? String == "manual-istra")
        #expect(payload["selectedTravelIds"] as? [String] == ["manual-istra"])
    }

    @MainActor
    @Test("automatic selected travel keeps plotmaps automatic payload")
    func automaticTravelKeepsPlotMapsPayload() async throws {
        let context = TestMapRepositoryContext()
        CapturingURLProtocol.setHandler { request in
            if request.url?.path == Endpoints.manualPOIs {
                return Self.response(status: 200, json: ["pois": []])
            }

            if request.url?.path == Endpoints.plotMaps {
                CapturingURLProtocol.recordBody(request.httpBody)
                return Self.response(
                    status: 200,
                    json: [
                        "baseRoutePoints": [
                            ["latitude": 46.1, "longitude": 14.6]
                        ],
                        "totalDistanceMeters": 456.0
                    ]
                )
            }

            return Self.response(status: 404, json: ["error": "not_found"])
        }

        let selection = TravelSelection(
            deviceId: 7,
            from: Date(timeIntervalSince1970: 1_777_000_000),
            to: Date(timeIntervalSince1970: 1_777_086_400),
            selectedTravelIds: ["auto-istra"],
            selectedTravels: [
                TravelSelection.SelectedTravel(
                    id: "auto-istra",
                    source: "auto",
                    deviceId: 7,
                    from: Date(timeIntervalSince1970: 1_777_000_000),
                    to: Date(timeIntervalSince1970: 1_777_086_400)
                )
            ]
        )

        let mapData = try await context.repository.loadMapData(selection: selection)
        let body = try #require(CapturingURLProtocol.recordedBodies.first)
        let payload = try Self.decodeJSONObject(body)

        #expect(mapData.baseRoutePoints.count == 1)
        #expect(payload["selectedTravelIds"] as? [String] == ["auto-istra"])
        #expect(payload["travelSource"] == nil)
        #expect(payload["travelId"] == nil)
    }

    private static func decodeJSONObject(_ data: Data) throws -> [String: Any] {
        try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private static func response(status: Int, json: Any) -> (HTTPURLResponse, Data) {
        let url = URL(string: "https://example.test")!
        let response = HTTPURLResponse(
            url: url,
            statusCode: status,
            httpVersion: nil,
            headerFields: ["Content-Type": "application/json"]
        )!
        let data = try! JSONSerialization.data(withJSONObject: json)
        return (response, data)
    }
}

@MainActor
private final class TestMapRepositoryContext {
    let repository: MapRepositoryImpl

    init() {
        CapturingURLProtocol.reset()

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [CapturingURLProtocol.self]
        let session = URLSession(configuration: config)
        let baseURL = URL(string: "https://example.test")!
        let tokenStore = MapRepositoryInMemoryTokenStore()
        let authService = MobileAuthService(baseURL: baseURL, session: session, tokenStore: tokenStore)
        let api = MobileAPIClient(baseURL: baseURL, session: session, authService: authService)
        let cacheStore = TravelCacheStore(coreDataStack: CoreDataStack(inMemory: true))
        repository = MapRepositoryImpl(api: api, cacheStore: cacheStore)
    }
}

private final class MapRepositoryInMemoryTokenStore: TokenStore, @unchecked Sendable {
    func loadAccessToken() -> String? { nil }
    func loadRefreshToken() -> String? { nil }
    func saveAccessToken(_ token: String) -> Bool { true }
    func saveRefreshToken(_ token: String) -> Bool { true }
    func clearAccessToken() -> Bool { true }
    func clearRefreshToken() -> Bool { true }
    func clearAllTokens() -> Bool { true }
}

private final class CapturingURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
    private static var bodies: [Data] = []

    static var recordedBodies: [Data] {
        lock.lock()
        defer { lock.unlock() }
        return bodies
    }

    static func reset() {
        lock.lock()
        handler = nil
        bodies = []
        lock.unlock()
    }

    static func setHandler(_ newHandler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)) {
        lock.lock()
        handler = newHandler
        lock.unlock()
    }

    static func recordBody(_ body: Data?) {
        guard let body else { return }
        lock.lock()
        bodies.append(body)
        lock.unlock()
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        Self.lock.lock()
        let handler = Self.handler
        Self.lock.unlock()

        guard let handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
