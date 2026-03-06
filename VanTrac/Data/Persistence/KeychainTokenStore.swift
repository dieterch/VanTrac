import Foundation
import Security

final class KeychainTokenStore: TokenStore, @unchecked Sendable {
    private let service: String
    private let accessTokenAccount = "mobile_api_access_token"
    private let refreshTokenAccount = "mobile_api_refresh_token"

    init(service: String = Bundle.main.bundleIdentifier ?? "VanTrac") {
        self.service = service
    }

    func loadAccessToken() -> String? {
        loadToken(for: accessTokenAccount)
    }

    func loadRefreshToken() -> String? {
        loadToken(for: refreshTokenAccount)
    }

    @discardableResult
    func saveAccessToken(_ token: String) -> Bool {
        saveToken(token, for: accessTokenAccount)
    }

    @discardableResult
    func saveRefreshToken(_ token: String) -> Bool {
        saveToken(token, for: refreshTokenAccount)
    }

    @discardableResult
    func clearAccessToken() -> Bool {
        clearToken(for: accessTokenAccount)
    }

    @discardableResult
    func clearRefreshToken() -> Bool {
        clearToken(for: refreshTokenAccount)
    }

    @discardableResult
    func clearAllTokens() -> Bool {
        let accessCleared = clearAccessToken()
        let refreshCleared = clearRefreshToken()
        return accessCleared && refreshCleared
    }

    // Backward-compatible helpers for older call sites.
    func loadToken() -> String? {
        loadAccessToken()
    }

    @discardableResult
    func saveToken(_ token: String) -> Bool {
        saveAccessToken(token)
    }

    @discardableResult
    func clearToken() -> Bool {
        clearAllTokens()
    }

    private func loadToken(for account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let token = String(data: data, encoding: .utf8),
              !token.isEmpty
        else {
            return nil
        }
        return token
    }

    @discardableResult
    private func saveToken(_ token: String, for account: String) -> Bool {
        guard let data = token.data(using: .utf8) else {
            return false
        }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess {
            return true
        }

        var addQuery = query
        for (key, value) in attributes {
            addQuery[key] = value
        }

        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        return addStatus == errSecSuccess
    }

    @discardableResult
    private func clearToken(for account: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}
