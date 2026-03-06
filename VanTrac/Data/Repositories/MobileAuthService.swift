import Foundation

actor MobileAuthService {
    private let baseURL: URL
    private let session: URLSession
    private let tokenStore: any TokenStore
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private var currentSession: AuthSession?
    private var refreshTask: Task<Bool, Never>?

    init(baseURL: URL, session: URLSession, tokenStore: any TokenStore) {
        self.baseURL = baseURL
        self.session = session
        self.tokenStore = tokenStore

        let accessToken = tokenStore.loadAccessToken()
        let refreshToken = tokenStore.loadRefreshToken()
        if let accessToken, !accessToken.isEmpty {
            currentSession = AuthSession(
                accessToken: accessToken,
                refreshToken: refreshToken,
                expiresAt: nil,
                refreshExpiresAt: nil,
                username: nil,
                role: nil
            )
        }
    }

    func hasStoredSession() -> Bool {
        if let token = currentSession?.accessToken, !token.isEmpty {
            return true
        }
        if let token = tokenStore.loadAccessToken(), !token.isEmpty {
            return true
        }
        if let refresh = tokenStore.loadRefreshToken(), !refresh.isEmpty {
            return true
        }
        return false
    }

    func accessToken() -> String? {
        if let token = currentSession?.accessToken, !token.isEmpty {
            return token
        }
        return tokenStore.loadAccessToken()
    }

    func login(username: String, password: String) async throws -> AuthSession {
        let request = MobileLoginRequestDTO(username: username, password: password)
        let response: MobileAuthResponseDTO = try await sendAuthRequest(
            path: Endpoints.mobileAuthLogin,
            method: "POST",
            body: request
        )
        let session = sessionFromAuthResponse(response)
        persist(session: session)
        return session
    }

    func refreshTokens() async -> Bool {
        if let refreshTask {
            return await refreshTask.value
        }

        let task = Task<Bool, Never> {
            await self.performRefresh()
        }
        refreshTask = task
        let result = await task.value
        refreshTask = nil
        return result
    }

    func logout() async {
        let refreshToken = currentSession?.refreshToken ?? tokenStore.loadRefreshToken()

        if let refreshToken, !refreshToken.isEmpty {
            let body = MobileLogoutRequestDTO(refreshToken: refreshToken)
            _ = try? await sendAuthRequest(
                path: Endpoints.mobileAuthLogout,
                method: "POST",
                body: body
            ) as MobileLogoutResponseDTO
        }

        clearSession()
    }

    func clearSession() {
        currentSession = nil
        _ = tokenStore.clearAllTokens()
    }

    private func performRefresh() async -> Bool {
        let storedRefreshToken = currentSession?.refreshToken ?? tokenStore.loadRefreshToken()
        guard let storedRefreshToken, !storedRefreshToken.isEmpty else {
            clearSession()
            return false
        }

        let request = MobileRefreshRequestDTO(refreshToken: storedRefreshToken)

        do {
            let response: MobileAuthResponseDTO = try await sendAuthRequest(
                path: Endpoints.mobileAuthRefresh,
                method: "POST",
                body: request
            )
            let session = sessionFromAuthResponse(response)
            persist(session: session)
            return true
        } catch {
            clearSession()
            return false
        }
    }

    private func sendAuthRequest<T: Decodable, B: Encodable>(
        path: String,
        method: String,
        body: B
    ) async throws -> T {
        let bodyData = try encoder.encode(body)
        return try await sendAuthRequest(path: path, method: method, bodyData: bodyData)
    }

    private func sendAuthRequest<T: Decodable>(
        path: String,
        method: String,
        bodyData: Data?
    ) async throws -> T {
        guard let url = makeURL(path: path) else {
            throw MobileAPIClient.ApiError.invalidURL(path)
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
            throw MobileAPIClient.ApiError.transport(urlError, url)
        }

        guard let http = response as? HTTPURLResponse else {
            throw MobileAPIClient.ApiError.invalidResponse
        }

        if http.statusCode == 401 {
            throw MobileAPIClient.ApiError.unauthorized(url, String(data: data, encoding: .utf8))
        }

        guard (200...299).contains(http.statusCode) else {
            throw MobileAPIClient.ApiError.statusCode(http.statusCode, String(data: data, encoding: .utf8), url)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw MobileAPIClient.ApiError.decodingFailed(error.localizedDescription)
        }
    }

    private func sessionFromAuthResponse(_ response: MobileAuthResponseDTO) -> AuthSession {
        AuthSession(
            accessToken: response.accessToken,
            refreshToken: response.refreshToken,
            expiresAt: response.exp.map { Date(timeIntervalSince1970: TimeInterval($0)) },
            refreshExpiresAt: response.refreshExp.map { Date(timeIntervalSince1970: TimeInterval($0)) },
            username: response.user,
            role: response.role
        )
    }

    private func persist(session: AuthSession) {
        currentSession = session
        _ = tokenStore.saveAccessToken(session.accessToken)
        if let refreshToken = session.refreshToken {
            _ = tokenStore.saveRefreshToken(refreshToken)
        } else {
            _ = tokenStore.clearRefreshToken()
        }
    }

    private func makeURL(path: String) -> URL? {
        let normalizedPath = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return baseURL.appendingPathComponent(normalizedPath)
    }
}
