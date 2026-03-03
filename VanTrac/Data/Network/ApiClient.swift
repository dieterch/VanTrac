import Foundation
import os

actor ApiClient {
    enum ApiError: Error {
        case invalidResponse
        case unauthorized(URL, String?)
        case statusCode(Int, String?, URL)
        case authenticationRequired(URL, URL?)
        case invalidURL(String)
        case decodingFailed(String)
        case transport(URLError, URL)
    }

    private let baseURL: URL
    private let session: URLSession
    private var bearerToken: String?
    private let logger = Logger(subsystem: "VanTrac", category: "API")
    private let encoder = JSONEncoder()
    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    init(baseURL: URL, timeout: TimeInterval = 30, bearerToken: String? = nil) {
        self.baseURL = baseURL
        self.bearerToken = bearerToken

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeout
        config.waitsForConnectivity = true
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.httpShouldSetCookies = true

        self.session = URLSession(configuration: config)
    }

    func setBearerToken(_ token: String?) {
        bearerToken = token
    }

    func request<T: Decodable>(_ path: String, method: String = "GET") async throws -> T {
        try await execute(path: path, method: method, bodyData: nil)
    }

    func request<T: Decodable, B: Encodable>(
        _ path: String,
        method: String = "POST",
        body: B
    ) async throws -> T {
        let bodyData = try encoder.encode(body)
        return try await execute(path: path, method: method, bodyData: bodyData)
    }

    private func execute<T: Decodable>(
        path: String,
        method: String,
        bodyData: Data?
    ) async throws -> T {
        guard let url = makeURL(path: path) else {
            throw ApiError.invalidURL(path)
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let bearerToken, !bearerToken.isEmpty {
            request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = bodyData

        let isLoginRequest = path == "/api/mobile/auth/login"
        if isLoginRequest {
            logger.info("Request start: \(method, privacy: .public) \(url.absoluteString, privacy: .public)")
        }

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError {
            if isLoginRequest {
                logger.error("Request transport failure: \(method, privacy: .public) \(url.absoluteString, privacy: .public) code=\(urlError.code.rawValue, privacy: .public) message=\(urlError.localizedDescription, privacy: .public)")
            }
            throw ApiError.transport(urlError, url)
        }

        guard let http = response as? HTTPURLResponse else {
            throw ApiError.invalidResponse
        }
        if isLoginRequest {
            logger.info("Request response: \(method, privacy: .public) \(url.absoluteString, privacy: .public) status=\(http.statusCode, privacy: .public)")
        }
        if (300...399).contains(http.statusCode) {
            let redirectURL = redirectURL(from: http, relativeTo: url)
            if isAuthenticationRedirect(redirectURL) {
                throw ApiError.authenticationRequired(url, redirectURL)
            }
        }
        if http.statusCode == 401 {
            let serverBody = String(data: data, encoding: .utf8)
            NotificationCenter.default.post(name: Notification.Name("ApiClientUnauthorized"), object: nil)
            throw ApiError.unauthorized(url, serverBody)
        }
        guard (200...299).contains(http.statusCode) else {
            let serverBody = String(data: data, encoding: .utf8)
            throw ApiError.statusCode(http.statusCode, serverBody, url)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw ApiError.decodingFailed(error.localizedDescription)
        }
    }

    private func makeURL(path: String) -> URL? {
        let normalizedPath = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return baseURL.appendingPathComponent(normalizedPath)
    }

    private func redirectURL(from response: HTTPURLResponse, relativeTo requestURL: URL) -> URL? {
        guard let location = response.value(forHTTPHeaderField: "Location"), !location.isEmpty else {
            return nil
        }
        return URL(string: location, relativeTo: requestURL)?.absoluteURL
    }

    private func isAuthenticationRedirect(_ redirectURL: URL?) -> Bool {
        guard let redirectURL else { return false }
        let host = redirectURL.host?.lowercased() ?? ""
        return host.contains("authelia") || redirectURL.absoluteString.lowercased().contains("authelia")
    }
}

extension ApiClient.ApiError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid server response."
        case .unauthorized(let requestURL, let body):
            if let body, !body.isEmpty {
                return "Unauthorized at \(requestURL.absoluteString): \(body)"
            }
            return "Unauthorized at \(requestURL.absoluteString)."
        case .authenticationRequired(let requestURL, let redirectURL):
            if let redirectURL {
                return "Authentication required for \(requestURL.absoluteString). Redirected to \(redirectURL.absoluteString)."
            }
            return "Authentication required for \(requestURL.absoluteString)."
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
