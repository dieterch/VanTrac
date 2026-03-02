import Foundation

actor ApiClient {
    enum ApiError: Error {
        case invalidResponse
        case statusCode(Int)
        case invalidURL(String)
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
        request.httpBody = bodyData

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ApiError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw ApiError.statusCode(http.statusCode)
        }

        return try decoder.decode(T.self, from: data)
    }

    private func makeURL(path: String) -> URL? {
        let normalizedPath = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return baseURL.appendingPathComponent(normalizedPath)
    }
}
