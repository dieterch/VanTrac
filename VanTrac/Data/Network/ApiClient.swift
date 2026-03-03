import Foundation

actor ApiClient {
    enum ApiError: Error {
        case invalidResponse
        case statusCode(Int, String?, URL)
        case invalidURL(String)
        case decodingFailed(String)
        case transport(URLError, URL)
    }

    private let baseURL: URL
    private let session: URLSession
    private let encoder = JSONEncoder()
    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    init(baseURL: URL, timeout: TimeInterval = 30) {
        self.baseURL = baseURL

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = timeout
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.httpShouldSetCookies = true

        self.session = URLSession(configuration: config)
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
        request.httpBody = bodyData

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
}

extension ApiClient.ApiError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid server response."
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
