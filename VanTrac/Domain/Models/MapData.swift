import Foundation

struct MapData: Hashable, Codable {
    let baseRoutePoints: [RoutePoint]
    let travelRouteGroups: [[RoutePoint]]
    let sideTrips: [SideTrip]
    let pois: [POI]
    let markerLocations: [MapMarker]
    let manualMarkerLocations: [MapMarker]
    let debugWarnings: [String]
    let totalDistanceMeters: Double
    let usedCache: Bool

    init(
        baseRoutePoints: [RoutePoint],
        travelRouteGroups: [[RoutePoint]] = [],
        sideTrips: [SideTrip],
        pois: [POI],
        markerLocations: [MapMarker],
        manualMarkerLocations: [MapMarker],
        debugWarnings: [String] = [],
        totalDistanceMeters: Double,
        usedCache: Bool
    ) {
        self.baseRoutePoints = baseRoutePoints
        self.travelRouteGroups = travelRouteGroups
        self.sideTrips = sideTrips
        self.pois = pois
        self.markerLocations = markerLocations
        self.manualMarkerLocations = manualMarkerLocations
        self.debugWarnings = debugWarnings
        self.totalDistanceMeters = totalDistanceMeters
        self.usedCache = usedCache
    }

    static let empty = MapData(
        baseRoutePoints: [],
        travelRouteGroups: [],
        sideTrips: [],
        pois: [],
        markerLocations: [],
        manualMarkerLocations: [],
        debugWarnings: [],
        totalDistanceMeters: 0,
        usedCache: false
    )

    private enum CodingKeys: String, CodingKey {
        case baseRoutePoints
        case travelRouteGroups
        case sideTrips
        case pois
        case markerLocations
        case manualMarkerLocations
        case debugWarnings
        case totalDistanceMeters
        case usedCache
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        baseRoutePoints = try container.decodeIfPresent([RoutePoint].self, forKey: .baseRoutePoints) ?? []
        travelRouteGroups = try container.decodeIfPresent([[RoutePoint]].self, forKey: .travelRouteGroups) ?? []
        sideTrips = try container.decodeIfPresent([SideTrip].self, forKey: .sideTrips) ?? []
        pois = try container.decodeIfPresent([POI].self, forKey: .pois) ?? []
        markerLocations = try container.decodeIfPresent([MapMarker].self, forKey: .markerLocations) ?? []
        manualMarkerLocations = try container.decodeIfPresent([MapMarker].self, forKey: .manualMarkerLocations) ?? []
        debugWarnings = try container.decodeIfPresent([String].self, forKey: .debugWarnings) ?? []
        totalDistanceMeters = try container.decodeIfPresent(Double.self, forKey: .totalDistanceMeters) ?? 0
        usedCache = try container.decodeIfPresent(Bool.self, forKey: .usedCache) ?? false
    }
}
