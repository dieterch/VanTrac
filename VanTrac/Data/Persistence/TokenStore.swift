import Foundation

protocol TokenStore: Sendable {
    func loadAccessToken() -> String?
    func loadRefreshToken() -> String?

    @discardableResult
    func saveAccessToken(_ token: String) -> Bool

    @discardableResult
    func saveRefreshToken(_ token: String) -> Bool

    @discardableResult
    func clearAccessToken() -> Bool

    @discardableResult
    func clearRefreshToken() -> Bool

    @discardableResult
    func clearAllTokens() -> Bool
}
