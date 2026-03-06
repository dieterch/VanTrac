import Foundation
import Testing
@testable import VanTrac

@Suite("Mobile Auth Flow", .serialized)
struct MobileAuthFlowTests {
    @Test("Login stores refresh token in keychain store")
    func loginStoresRefreshToken() async throws {
        let context = TestContext()

        TestURLProtocol.setHandler { request in
            if request.url?.path == Endpoints.mobileAuthLogin {
                return response(
                    status: 200,
                    json: [
                        "success": true,
                        "accessToken": "access-1",
                        "exp": 1_900_000_000,
                        "refreshToken": "refresh-1",
                        "refreshExp": 1_900_000_900,
                        "user": "tester",
                        "role": "admin"
                    ]
                )
            }
            return response(status: 404, json: ["error": "not_found"])
        }

        _ = try await context.authService.login(username: "u", password: "p")

        #expect(context.tokenStore.loadRefreshToken() == "refresh-1")
    }

    @Test("401 triggers refresh and original request retry")
    func unauthorizedRefreshesAndRetries() async throws {
        let context = TestContext(
            initialAccessToken: "old-access",
            initialRefreshToken: "old-refresh"
        )

        let counter = Counter()

        TestURLProtocol.setHandler { request in
            let path = request.url?.path ?? ""
            if path == Endpoints.mobileAuthRefresh {
                counter.incrementRefresh()
                return response(
                    status: 200,
                    json: [
                        "success": true,
                        "accessToken": "new-access",
                        "exp": 1_900_000_000,
                        "refreshToken": "new-refresh",
                        "refreshExp": 1_900_000_900,
                        "user": "tester",
                        "role": "admin"
                    ]
                )
            }

            if path == Endpoints.travels {
                let auth = request.value(forHTTPHeaderField: "Authorization") ?? ""
                if auth == "Bearer old-access" {
                    return response(status: 401, json: ["error": "unauthorized"])
                }
                if auth == "Bearer new-access" {
                    return response(status: 200, json: [["id": "t1", "title": "Trip", "deviceId": 1, "from": "2019-05-18T08:32:12.000+0000", "to": "2019-05-18T09:32:12.000+0000"]])
                }
            }

            return response(status: 404, json: ["error": "not_found"])
        }

        let result: TravelsResponseDTO = try await context.apiClient.request(
            Endpoints.travels,
            method: "POST",
            body: TravelsRequestDTO(deviceId: nil, from: nil, to: nil)
        )

        #expect(result.travels.count == 1)
        #expect(counter.refreshCount == 1)
        #expect(context.tokenStore.loadAccessToken() == "new-access")
        #expect(context.tokenStore.loadRefreshToken() == "new-refresh")
    }

    @Test("Parallel 401 requests cause exactly one refresh call")
    func parallelRequestsShareSingleRefresh() async throws {
        let context = TestContext(
            initialAccessToken: "old-access",
            initialRefreshToken: "old-refresh"
        )

        let counter = Counter()

        TestURLProtocol.setHandler { request in
            let path = request.url?.path ?? ""
            if path == Endpoints.mobileAuthRefresh {
                counter.incrementRefresh()
                return response(
                    status: 200,
                    json: [
                        "success": true,
                        "accessToken": "new-access",
                        "exp": 1_900_000_000,
                        "refreshToken": "new-refresh",
                        "refreshExp": 1_900_000_900,
                        "user": "tester",
                        "role": "admin"
                    ]
                )
            }

            if path == Endpoints.travels {
                let auth = request.value(forHTTPHeaderField: "Authorization") ?? ""
                if auth == "Bearer old-access" {
                    return response(status: 401, json: ["error": "unauthorized"])
                }
                if auth == "Bearer new-access" {
                    return response(status: 200, json: [["id": "t1", "title": "Trip", "deviceId": 1, "from": "2019-05-18T08:32:12.000+0000", "to": "2019-05-18T09:32:12.000+0000"]])
                }
            }

            return response(status: 404, json: ["error": "not_found"])
        }

        try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0..<5 {
                group.addTask {
                    let response: TravelsResponseDTO = try await context.apiClient.request(
                        Endpoints.travels,
                        method: "POST",
                        body: TravelsRequestDTO(deviceId: nil, from: nil, to: nil)
                    )
                    return response.travels.count
                }
            }

            var total = 0
            for try await count in group {
                total += count
            }
            #expect(total == 5)
        }

        #expect(counter.refreshCount == 1)
    }

    @Test("Refresh failure clears session")
    func refreshFailureClearsSession() async {
        let context = TestContext(
            initialAccessToken: "old-access",
            initialRefreshToken: "old-refresh"
        )

        TestURLProtocol.setHandler { request in
            let path = request.url?.path ?? ""
            if path == Endpoints.mobileAuthRefresh {
                return response(status: 401, json: ["error": "unauthorized"])
            }

            if path == Endpoints.travels {
                return response(status: 401, json: ["error": "unauthorized"])
            }

            return response(status: 404, json: ["error": "not_found"])
        }

        do {
            let _: TravelsResponseDTO = try await context.apiClient.request(
                Endpoints.travels,
                method: "POST",
                body: TravelsRequestDTO(deviceId: nil, from: nil, to: nil)
            )
            Issue.record("Expected request to fail with unauthorized")
        } catch {
            #expect(true)
        }

        #expect(await context.authService.hasStoredSession() == false)
        #expect(context.tokenStore.loadAccessToken() == nil)
        #expect(context.tokenStore.loadRefreshToken() == nil)
    }

    @Test("Logout clears keychain and in-memory session")
    func logoutClearsAllTokens() async throws {
        let context = TestContext(
            initialAccessToken: "old-access",
            initialRefreshToken: "old-refresh"
        )

        let counter = Counter()

        TestURLProtocol.setHandler { request in
            if request.url?.path == Endpoints.mobileAuthLogout {
                counter.incrementLogout()
                return response(status: 200, json: ["success": true])
            }
            return response(status: 404, json: ["error": "not_found"])
        }

        await context.authService.logout()

        #expect(counter.logoutCount == 1)
        #expect(await context.authService.hasStoredSession() == false)
        #expect(context.tokenStore.loadAccessToken() == nil)
        #expect(context.tokenStore.loadRefreshToken() == nil)
    }
}

private final class Counter {
    private let lock = NSLock()
    private var _refreshCount = 0
    private var _logoutCount = 0

    var refreshCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return _refreshCount
    }

    var logoutCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return _logoutCount
    }

    func incrementRefresh() {
        lock.lock()
        _refreshCount += 1
        lock.unlock()
    }

    func incrementLogout() {
        lock.lock()
        _logoutCount += 1
        lock.unlock()
    }
}

private final class TestContext {
    let tokenStore: InMemoryTokenStore
    let authService: MobileAuthService
    let apiClient: MobileAPIClient

    init(initialAccessToken: String? = nil, initialRefreshToken: String? = nil) {
        tokenStore = InMemoryTokenStore()
        _ = tokenStore.clearAllTokens()

        if let initialAccessToken {
            _ = tokenStore.saveAccessToken(initialAccessToken)
        }
        if let initialRefreshToken {
            _ = tokenStore.saveRefreshToken(initialRefreshToken)
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [TestURLProtocol.self]
        let session = URLSession(configuration: config)

        let baseURL = URL(string: "https://example.test")!
        authService = MobileAuthService(baseURL: baseURL, session: session, tokenStore: tokenStore)
        apiClient = MobileAPIClient(baseURL: baseURL, session: session, authService: authService)
    }

    deinit {
        _ = tokenStore.clearAllTokens()
    }
}

private final class InMemoryTokenStore: TokenStore, @unchecked Sendable {
    private let lock = NSLock()
    private var accessToken: String?
    private var refreshToken: String?

    func loadAccessToken() -> String? {
        lock.lock()
        defer { lock.unlock() }
        return accessToken
    }

    func loadRefreshToken() -> String? {
        lock.lock()
        defer { lock.unlock() }
        return refreshToken
    }

    @discardableResult
    func saveAccessToken(_ token: String) -> Bool {
        lock.lock()
        accessToken = token
        lock.unlock()
        return true
    }

    @discardableResult
    func saveRefreshToken(_ token: String) -> Bool {
        lock.lock()
        refreshToken = token
        lock.unlock()
        return true
    }

    @discardableResult
    func clearAccessToken() -> Bool {
        lock.lock()
        accessToken = nil
        lock.unlock()
        return true
    }

    @discardableResult
    func clearRefreshToken() -> Bool {
        lock.lock()
        refreshToken = nil
        lock.unlock()
        return true
    }

    @discardableResult
    func clearAllTokens() -> Bool {
        lock.lock()
        accessToken = nil
        refreshToken = nil
        lock.unlock()
        return true
    }
}

private final class TestURLProtocol: URLProtocol {
    private static let lock = NSLock()
    private static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    static func setHandler(_ newHandler: @escaping (URLRequest) throws -> (HTTPURLResponse, Data)) {
        lock.lock()
        handler = newHandler
        lock.unlock()
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        TestURLProtocol.lock.lock()
        let handler = TestURLProtocol.handler
        TestURLProtocol.lock.unlock()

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

private func response(status: Int, json: Any) -> (HTTPURLResponse, Data) {
    let url = URL(string: "https://example.test")!
    let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
    let data = try! JSONSerialization.data(withJSONObject: json)
    return (response, data)
}
