import Foundation

actor MobileAPIClient {
    enum ApiError: Error {
        case invalidResponse
        case unauthorized(URL, String?)
        case statusCode(Int, String?, URL)
        case invalidURL(String)
        case decodingFailed(String)
        case transport(URLError, URL)
    }

    private let baseURL: URL
    private let session: URLSession
    private let authService: MobileAuthService
    private let encoder = JSONEncoder()
    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    init(baseURL: URL, session: URLSession, authService: MobileAuthService) {
        self.baseURL = baseURL
        self.session = session
        self.authService = authService
    }

    static func makeSession(timeout: TimeInterval) -> URLSession {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeout
        config.waitsForConnectivity = true
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.httpShouldSetCookies = true
        return URLSession(configuration: config)
    }

    func request<T: Decodable>(_ path: String, method: String = "GET") async throws -> T {
        try await execute(path: path, method: method, bodyData: nil, allowRefresh: true)
    }

    func request<T: Decodable, B: Encodable>(
        _ path: String,
        method: String = "POST",
        body: B
    ) async throws -> T {
        let bodyData = try encoder.encode(body)
        return try await execute(path: path, method: method, bodyData: bodyData, allowRefresh: true)
    }

    private func execute<T: Decodable>(
        path: String,
        method: String,
        bodyData: Data?,
        allowRefresh: Bool
    ) async throws -> T {
        guard let url = makeURL(path: path) else {
            throw ApiError.invalidURL(path)
        }

        let usedToken = await authService.accessToken()
        let request = makeRequest(url: url, method: method, bodyData: bodyData, bearerToken: usedToken)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            throw ApiError.transport(urlError, url)
        }

        guard let http = response as? HTTPURLResponse else {
            throw ApiError.invalidResponse
        }

        if http.statusCode == 401 {
            if allowRefresh && shouldAttemptRefresh(for: path) {
                let latestToken = await authService.accessToken()
                if let latestToken,
                   let usedToken,
                   !latestToken.isEmpty,
                   latestToken != usedToken {
                    return try await execute(path: path, method: method, bodyData: bodyData, allowRefresh: false)
                }

                let didRefresh = await authService.refreshTokens()
                if didRefresh {
                    return try await execute(path: path, method: method, bodyData: bodyData, allowRefresh: false)
                }
            }

            NotificationCenter.default.post(name: Notification.Name("ApiClientUnauthorized"), object: nil)
            throw ApiError.unauthorized(url, String(data: data, encoding: .utf8))
        }

        guard (200...299).contains(http.statusCode) else {
            throw ApiError.statusCode(http.statusCode, String(data: data, encoding: .utf8), url)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw ApiError.decodingFailed(error.localizedDescription)
        }
    }

    private func shouldAttemptRefresh(for path: String) -> Bool {
        path != Endpoints.mobileAuthLogin && path != Endpoints.mobileAuthRefresh && path != Endpoints.mobileAuthLogout
    }

    private func makeRequest(url: URL, method: String, bodyData: Data?, bearerToken: String?) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = bodyData

        if let token = bearerToken, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        return request
    }

    private func makeURL(path: String) -> URL? {
        let normalizedPath = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return baseURL.appendingPathComponent(normalizedPath)
    }
}

extension MobileAPIClient.ApiError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid server response."
        case .unauthorized(let requestURL, let body):
            if let body, !body.isEmpty {
                return "Unauthorized at \(requestURL.absoluteString): \(body)"
            }
            return "Unauthorized at \(requestURL.absoluteString)."
        case .statusCode(let code, let body, let url):
            if let body, !body.isEmpty {
                return "Server returned HTTP \(code) at \(url.absoluteString): \(body)"
            }
            return "Server returned HTTP \(code) at \(url.absoluteString)."
        case .invalidURL(let path):
            return "Invalid API URL for path: \(path)"
        case .decodingFailed(let message):
            return "Failed to decode server response: \(message)"
        case .transport(let urlError, let url):
            return "Network error at \(url.absoluteString): \(urlError.localizedDescription)"
        }
    }
}
