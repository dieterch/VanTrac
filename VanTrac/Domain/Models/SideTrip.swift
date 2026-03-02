import Foundation

struct SideTrip: Identifiable, Hashable {
    let id: String
    let points: [RoutePoint]
}

nonisolated extension SideTrip: Codable {}
