import Foundation
import CoreLocation

struct RoutePoint: Hashable {
    let latitude: Double
    let longitude: Double
    let timestamp: Date?

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

nonisolated extension RoutePoint: Codable {}
