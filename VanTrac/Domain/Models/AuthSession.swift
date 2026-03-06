import Foundation

struct AuthSession {
    let accessToken: String
    let refreshToken: String?
    let expiresAt: Date?
    let refreshExpiresAt: Date?
    let username: String?
    let role: String?

    var token: String {
        accessToken
    }
}
