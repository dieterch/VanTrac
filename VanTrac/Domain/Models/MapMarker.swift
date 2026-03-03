import Foundation
import CoreLocation

struct MapMarker: Identifiable, Hashable {
    let id: String
    let key: String
    let title: String
    let lat: Double
    let lng: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }
}

nonisolated extension MapMarker: Codable {}
