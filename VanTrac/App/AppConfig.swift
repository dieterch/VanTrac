import Foundation

enum AppConfig {
    private static let apiBaseURLKey = "API_BASE_URL"
    private static let requestTimeoutKey = "REQUEST_TIMEOUT_SECONDS"
    private static let authModeKey = "AUTH_MODE"
    private static let defaultTravelDeviceIDKey = "TRAVELS_DEFAULT_DEVICE_ID"
    private static let defaultTravelDaysBackKey = "TRAVELS_DEFAULT_DAYS_BACK"
    private static let defaultTravelStartDateKey = "TRAVELS_DEFAULT_START_DATE"

    static let apiBaseURL: URL = {
        if let value = ProcessInfo.processInfo.environment[apiBaseURLKey],
           let url = URL(string: value),
           !value.isEmpty {
            return url
        }

        if let value = UserDefaults.standard.string(forKey: apiBaseURLKey),
           let url = URL(string: value),
           !value.isEmpty {
            return url
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: apiBaseURLKey) as? String,
           let url = URL(string: value),
           !value.isEmpty {
            return url
        }

        // fallback ?
        #if DEBUG
        // return URL(string: "http://192.168.15.198:5999")!
        return URL(string: "https://dtraccar.home.smallfamilybusiness.net")!
        #else
        return URL(string: "https://dtraccar.smallfamilybusiness.net")!
        #endif

    }()

    static let requestTimeout: TimeInterval = {
        if let value = ProcessInfo.processInfo.environment[requestTimeoutKey],
           let timeout = TimeInterval(value) {
            return timeout
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: requestTimeoutKey) as? String,
           let timeout = TimeInterval(value) {
            return timeout
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: requestTimeoutKey) as? NSNumber {
            return value.doubleValue
        }

        return 30
    }()

    static let authMode: String = {
        if let value = ProcessInfo.processInfo.environment[authModeKey],
           !value.isEmpty {
            return value
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: authModeKey) as? String,
           !value.isEmpty {
            return value
        }

        return "cookie"
    }()

    static let defaultTravelDeviceID: Int? = {
        if let value = ProcessInfo.processInfo.environment[defaultTravelDeviceIDKey],
           let parsed = Int(value) {
            return parsed
        }

        if let value = UserDefaults.standard.string(forKey: defaultTravelDeviceIDKey),
           let parsed = Int(value) {
            return parsed
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDeviceIDKey) as? String,
           let parsed = Int(value) {
            return parsed
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDeviceIDKey) as? NSNumber {
            return value.intValue
        }

        #if DEBUG
        return 4
        #else
        return nil
        #endif
    }()

    static let defaultTravelStartDate: Date? = {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime]

        if let value = ProcessInfo.processInfo.environment[defaultTravelStartDateKey],
           let date = isoFormatter.date(from: value) {
            return date
        }

        if let value = UserDefaults.standard.string(forKey: defaultTravelStartDateKey),
           let date = isoFormatter.date(from: value) {
            return date
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelStartDateKey) as? String,
           let date = isoFormatter.date(from: value) {
            return date
        }

        return isoFormatter.date(from: "2019-05-05T00:00:00Z")
    }()

    static let defaultTravelDaysBack: Int = {
        if let value = ProcessInfo.processInfo.environment[defaultTravelDaysBackKey],
           let parsed = Int(value),
           parsed > 0 {
            return parsed
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDaysBackKey) as? String,
           let parsed = Int(value),
           parsed > 0 {
            return parsed
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDaysBackKey) as? NSNumber,
           value.intValue > 0 {
            return value.intValue
        }

        return 7
    }()
}
