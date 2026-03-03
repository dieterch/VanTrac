import Foundation
import CoreLocation

struct MapMarker: Identifiable, Hashable {
    let id: String
    let title: String
    let latitude: Double
    let longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

nonisolated extension MapMarker: Codable {}
