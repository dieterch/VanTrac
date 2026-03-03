import Foundation

protocol AuthRepository {
    func hasStoredSession() -> Bool
    func login(username: String, password: String) async throws -> AuthSession
    func logout() async
}
