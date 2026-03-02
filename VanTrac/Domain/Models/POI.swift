import Foundation

struct POI: Identifiable, Hashable {
    let id: String
    let title: String
    let latitude: Double
    let longitude: Double
}

nonisolated extension POI: Codable {}
