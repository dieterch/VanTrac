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

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case deviceId
        case from
        case to
        case von
        case bis
        case distance
        case distanceMeters
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        deviceId = try container.decodeIfPresent(Int.self, forKey: .deviceId)
        from = try container.decodeIfPresent(String.self, forKey: .from)
            ?? container.decodeIfPresent(String.self, forKey: .von)
        to = try container.decodeIfPresent(String.self, forKey: .to)
            ?? container.decodeIfPresent(String.self, forKey: .bis)
        distanceMeters = try container.decodeIfPresent(Double.self, forKey: .distanceMeters)
            ?? container.decodeIfPresent(Double.self, forKey: .distance)
    }
}

struct TravelsResponseDTO: Decodable {
    let travels: [TravelDTO]

    init(from decoder: Decoder) throws {
        if let array = try? [TravelDTO](from: decoder) {
            travels = array
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        travels = try container.decodeIfPresent([TravelDTO].self, forKey: .travels) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case travels
    }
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
