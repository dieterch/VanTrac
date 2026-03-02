import Foundation

struct TravelsRequestDTO: Encodable {
    let deviceId: Int?
    let from: String?
    let to: String?
}

struct TravelDTO: Decodable {
    let id: String?
    let title: String?
    let deviceId: Int?
    let from: String?
    let to: String?
    let distanceMeters: Double?
}

struct TravelsResponseDTO: Decodable {
    let travels: [TravelDTO]?
}

struct PlotMapsRequestDTO: Encodable {
    let deviceId: Int
    let from: String
    let to: String
    let selectedTravelIds: [String]
}

struct RoutePointDTO: Codable {
    let latitude: Double?
    let longitude: Double?
    let timestamp: String?
}

struct SideTripDTO: Codable {
    let id: String?
    let points: [RoutePointDTO]?
}

struct POIDTO: Codable {
    let id: String?
    let title: String?
    let latitude: Double?
    let longitude: Double?
}

struct PlotMapsResponseDTO: Decodable {
    let baseRoutePoints: [RoutePointDTO]?
    let sideTrips: [SideTripDTO]?
    let pois: [POIDTO]?
    let totalDistanceMeters: Double?
}

struct ManualTravelDTO: Decodable {
    let id: String?
    let title: String?
    let from: String?
    let to: String?
}

struct ManualTravelsResponseDTO: Decodable {
    let travels: [ManualTravelDTO]?
}

struct ManualPOIsResponseDTO: Decodable {
    let pois: [POIDTO]?
}

struct ManualRouteRequestDTO: Encodable {
    let deviceId: Int
    let from: String
    let to: String
}

struct ManualRouteResponseDTO: Decodable {
    let points: [RoutePointDTO]?
}

struct EventsRequestDTO: Encodable {
    let deviceId: Int
    let from: String
    let to: String
}

struct EventDTO: Decodable {
    let id: String?
    let type: String?
    let timestamp: String?
    let latitude: Double?
    let longitude: Double?
}

struct EventsResponseDTO: Decodable {
    let events: [EventDTO]?
}
