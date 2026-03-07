import Foundation

enum Endpoints {
    static let travels = "/api/travels"
    static let settingsPublic = "/api/settings/public"
    static let plotMaps = "/api/plotmaps"
    static let mobileAuthLogin = "/api/mobile/auth/login"
    static let mobileAuthRefresh = "/api/mobile/auth/refresh"
    static let mobileAuthLogout = "/api/mobile/auth/logout"
    static let manualTravels = "/api/manual-travels"
    static let manualPOIs = "/api/manual-pois"
    static let manualRoute = "/api/manual-route"
    static let events = "/api/events"

    static func wordpressPosts(key: String) -> String {
        let encoded = key.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? key
        return "/api/wordpress/posts/\(encoded)"
    }
}
