import Foundation

struct MapData: Hashable {
    let baseRoutePoints: [RoutePoint]
    let sideTrips: [SideTrip]
    let pois: [POI]
    let markerLocations: [MapMarker]
    let totalDistanceMeters: Double
    let usedCache: Bool

    static let empty = MapData(
        baseRoutePoints: [],
        sideTrips: [],
        pois: [],
        markerLocations: [],
        totalDistanceMeters: 0,
        usedCache: false
    )
}

nonisolated extension MapData: Codable {}
