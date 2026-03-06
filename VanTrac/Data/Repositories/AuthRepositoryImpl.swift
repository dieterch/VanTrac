import Foundation

struct AuthRepositoryImpl: AuthRepository {
    let authService: MobileAuthService

    func hasStoredSession() async -> Bool {
        await authService.hasStoredSession()
    }

    func login(username: String, password: String) async throws -> AuthSession {
        try await authService.login(username: username, password: password)
    }

    func logout() async {
        await authService.logout()
    }
}
