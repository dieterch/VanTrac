import Foundation

struct AuthRepositoryImpl: AuthRepository {
    let api: ApiClient
    let tokenStore: KeychainTokenStore

    func hasStoredSession() -> Bool {
        if let token = tokenStore.loadToken(), !token.isEmpty {
            return true
        }
        return false
    }

    func login(username: String, password: String) async throws -> AuthSession {
        let request = MobileLoginRequestDTO(username: username, password: password)
        let response: MobileLoginResponseDTO = try await api.request(Endpoints.mobileAuthLogin, method: "POST", body: request)

        _ = tokenStore.saveToken(response.token)
        await api.setBearerToken(response.token)

        let expiresAt = response.exp.map { Date(timeIntervalSince1970: TimeInterval($0)) }
        return AuthSession(
            token: response.token,
            expiresAt: expiresAt,
            username: response.user,
            role: response.role
        )
    }

    func logout() async {
        _ = tokenStore.clearToken()
        await api.setBearerToken(nil)
    }
}
