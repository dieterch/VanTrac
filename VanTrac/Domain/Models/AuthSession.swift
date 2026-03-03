import Foundation

struct AuthSession {
    let token: String
    let expiresAt: Date?
    let username: String?
    let role: String?
}
