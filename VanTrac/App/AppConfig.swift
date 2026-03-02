import Foundation

enum AppConfig {
    static let apiBaseURL: URL = {
        if let value = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
           let url = URL(string: value),
           !value.isEmpty {
            return url
        }
        return URL(string: "http://127.0.0.1:5999")!
    }()

    static let requestTimeout: TimeInterval = {
        if let value = Bundle.main.object(forInfoDictionaryKey: "REQUEST_TIMEOUT_SECONDS") as? String,
           let timeout = TimeInterval(value) {
            return timeout
        }
        if let value = Bundle.main.object(forInfoDictionaryKey: "REQUEST_TIMEOUT_SECONDS") as? NSNumber {
            return value.doubleValue
        }
        return 30
    }()

    static let authMode: String = {
        if let value = Bundle.main.object(forInfoDictionaryKey: "AUTH_MODE") as? String,
           !value.isEmpty {
            return value
        }
        return "cookie"
    }()
}
