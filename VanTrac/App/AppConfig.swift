import Foundation

enum AppConfig {
    private static let apiBaseURLEnvKey = "API_BASE_URL"
    private static let requestTimeoutEnvKey = "REQUEST_TIMEOUT_SECONDS"
    private static let authModeEnvKey = "AUTH_MODE"
    private static let defaultTravelDeviceIDEnvKey = "TRAVELS_DEFAULT_DEVICE_ID"
    private static let defaultTravelDaysBackEnvKey = "TRAVELS_DEFAULT_DAYS_BACK"
    private static let defaultTravelStartDateEnvKey = "TRAVELS_DEFAULT_START_DATE"

    private static let apiBaseURLInfoKey = "VanTracAPIBaseURL"
    private static let requestTimeoutInfoKey = "VanTracRequestTimeoutSeconds"
    private static let authModeInfoKey = "VanTracAuthMode"
    private static let defaultTravelDeviceIDInfoKey = "VanTracTravelsDefaultDeviceID"
    private static let defaultTravelDaysBackInfoKey = "VanTracTravelsDefaultDaysBack"
    private static let defaultTravelStartDateInfoKey = "VanTracTravelsDefaultStartDate"

    static let apiBaseURL: URL = {
        if let value = ProcessInfo.processInfo.environment[apiBaseURLEnvKey],
           let url = URL(string: value),
           !value.isEmpty {
            return url
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: apiBaseURLInfoKey) as? String,
           let url = URL(string: value),
           !value.isEmpty {
            return url
        }

        #if DEBUG
        let fallback = URL(string: "https://dtraccar.smallfamilybusiness.net")!
        NSLog("Missing API_BASE_URL in Info.plist and Launch Environment. Using debug fallback: %@", fallback.absoluteString)
        return fallback
        #else
        return URL(string: "https://dtraccar.smallfamilybusiness.net")!
        #endif

    }()

    static let requestTimeout: TimeInterval = {
        if let value = ProcessInfo.processInfo.environment[requestTimeoutEnvKey],
           let timeout = TimeInterval(value) {
            return timeout
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: requestTimeoutInfoKey) as? String,
           let timeout = TimeInterval(value) {
            return timeout
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: requestTimeoutInfoKey) as? NSNumber {
            return value.doubleValue
        }

        return 30
    }()

    static let authMode: String = {
        if let value = ProcessInfo.processInfo.environment[authModeEnvKey],
           !value.isEmpty {
            return value
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: authModeInfoKey) as? String,
           !value.isEmpty {
            return value
        }

        return "cookie"
    }()

    static let defaultTravelDeviceID: Int? = {
        if let value = ProcessInfo.processInfo.environment[defaultTravelDeviceIDEnvKey],
           let parsed = Int(value) {
            return parsed
        }

        if let value = UserDefaults.standard.string(forKey: defaultTravelDeviceIDEnvKey),
           let parsed = Int(value) {
            return parsed
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDeviceIDInfoKey) as? String,
           let parsed = Int(value) {
            return parsed
        }
        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDeviceIDInfoKey) as? String {
            NSLog("TRAVELS_DEFAULT_DEVICE_ID exists in Info.plist but is not numeric: %@", value)
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDeviceIDInfoKey) as? NSNumber {
            return value.intValue
        }

        if let nestedValue = infoDictionaryValue(forUnderscorePath: defaultTravelDeviceIDEnvKey) {
            if let stringValue = nestedValue as? String, let parsed = Int(stringValue) {
                return parsed
            }
            if let numberValue = nestedValue as? NSNumber {
                return numberValue.intValue
            }
        }

        NSLog("Missing TRAVELS_DEFAULT_DEVICE_ID in Launch Environment and Info.plist.")
        return nil
    }()

    static let defaultTravelStartDate: Date? = {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime]

        if let value = ProcessInfo.processInfo.environment[defaultTravelStartDateEnvKey],
           let date = isoFormatter.date(from: value) {
            return date
        }

        if let value = UserDefaults.standard.string(forKey: defaultTravelStartDateEnvKey),
           let date = isoFormatter.date(from: value) {
            return date
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelStartDateInfoKey) as? String,
           let date = isoFormatter.date(from: value) {
            return date
        }

        return isoFormatter.date(from: "2019-05-05T00:00:00Z")
    }()

    static let defaultTravelDaysBack: Int = {
        if let value = ProcessInfo.processInfo.environment[defaultTravelDaysBackEnvKey],
           let parsed = Int(value),
           parsed > 0 {
            return parsed
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDaysBackInfoKey) as? String,
           let parsed = Int(value),
           parsed > 0 {
            return parsed
        }

        if let value = Bundle.main.object(forInfoDictionaryKey: defaultTravelDaysBackInfoKey) as? NSNumber,
           value.intValue > 0 {
            return value.intValue
        }

        return 7
    }()
}

private func infoDictionaryValue(forUnderscorePath key: String) -> Any? {
    let components = key.split(separator: "_").map(String.init)
    guard !components.isEmpty else { return nil }

    var current: Any? = Bundle.main.infoDictionary
    for component in components {
        guard let dictionary = current as? [String: Any] else {
            return nil
        }
        current = dictionary[component]
    }
    return current
}
