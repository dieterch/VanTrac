import Foundation

struct MobileLoginRequestDTO: Encodable {
    let username: String
    let password: String
}

struct MobileLoginResponseDTO: Decodable {
    let success: Bool?
    let token: String
    let exp: Int?
    let user: String?
    let role: String?
}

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

struct RoutePointDTO: Decodable {
    let latitude: Double?
    let longitude: Double?
    let timestamp: String?

    private enum CodingKeys: String, CodingKey {
        case latitude
        case lat
        case longitude
        case lng
        case lon
        case timestamp
        case fixTime
        case deviceTime
        case serverTime
    }

    init(latitude: Double?, longitude: Double?, timestamp: String?) {
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        latitude = try container.decodeIfPresent(Double.self, forKey: .latitude)
            ?? container.decodeIfPresent(Double.self, forKey: .lat)
        longitude = try container.decodeIfPresent(Double.self, forKey: .longitude)
            ?? container.decodeIfPresent(Double.self, forKey: .lng)
            ?? container.decodeIfPresent(Double.self, forKey: .lon)
        timestamp = try container.decodeIfPresent(String.self, forKey: .timestamp)
            ?? container.decodeIfPresent(String.self, forKey: .fixTime)
            ?? container.decodeIfPresent(String.self, forKey: .deviceTime)
            ?? container.decodeIfPresent(String.self, forKey: .serverTime)
    }
}

struct SideTripDTO: Decodable {
    let id: String?
    let points: [RoutePointDTO]?
}

struct POIDTO: Decodable {
    let id: String?
    let title: String?
    let latitude: Double?
    let longitude: Double?
}

struct MarkerLocationDTO: Decodable {
    let id: String?
    let key: String?
    let title: String?
    let latitude: Double?
    let longitude: Double?
    let link: String?
    let wordpressPosts: [WordPressPostDTO]?

    private struct DynamicCodingKey: CodingKey {
        var stringValue: String
        var intValue: Int?

        init?(stringValue: String) {
            self.stringValue = stringValue
            self.intValue = nil
        }

        init?(intValue: Int) {
            self.stringValue = "\(intValue)"
            self.intValue = intValue
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DynamicCodingKey.self)

        id = Self.decodeString(forKeys: ["id", "key", "locationId"], from: container)
        key = Self.decodeString(forKeys: ["key", "id", "locationId"], from: container)
        title = Self.decodeString(forKeys: ["title", "name", "label", "address"], from: container)
        latitude = Self.decodeDouble(forKeys: ["latitude", "lat"], from: container)
        longitude = Self.decodeDouble(forKeys: ["longitude", "lng", "lon"], from: container)
        link = Self.decodeString(forKeys: ["link", "url", "wordpressLink"], from: container)
        wordpressPosts = Self.decodeWordPressPosts(from: container)
    }

    private static func decodeString(
        forKeys keys: [String],
        from container: KeyedDecodingContainer<DynamicCodingKey>
    ) -> String? {
        for key in keys {
            guard let codingKey = DynamicCodingKey(stringValue: key) else {
                continue
            }
            do {
                if let value = try container.decodeIfPresent(String.self, forKey: codingKey) {
                    return value
                }
            } catch {
                continue
            }
        }
        return nil
    }

    private static func decodeDouble(
        forKeys keys: [String],
        from container: KeyedDecodingContainer<DynamicCodingKey>
    ) -> Double? {
        for key in keys {
            guard let codingKey = DynamicCodingKey(stringValue: key) else {
                continue
            }
            do {
                if let value = try container.decodeIfPresent(Double.self, forKey: codingKey) {
                    return value
                }
            } catch {
                // Fallback for servers encoding coordinates as strings.
                do {
                    if let stringValue = try container.decodeIfPresent(String.self, forKey: codingKey),
                       let value = Double(stringValue) {
                        return value
                    }
                } catch {
                    continue
                }
            }
        }
        return nil
    }

    private static func decodeWordPressPosts(
        from container: KeyedDecodingContainer<DynamicCodingKey>
    ) -> [WordPressPostDTO]? {
        let keys = ["wordpressPosts", "posts", "wordpress_posts"]
        for key in keys {
            guard let codingKey = DynamicCodingKey(stringValue: key) else {
                continue
            }
            if let posts = try? container.decodeIfPresent([WordPressPostDTO].self, forKey: codingKey) {
                return posts
            }
        }
        return nil
    }
}

struct WordPressPostDTO: Decodable {
    let link: String?
}

struct PlotMapsResponseDTO: Decodable {
    let baseRoutePoints: [RoutePointDTO]?
    let sideTrips: [SideTripDTO]?
    let pois: [POIDTO]?
    let markerLocations: [MarkerLocationDTO]?
    let wordpressPosts: [String: [WordPressPostDTO]]?
    let totalDistanceMeters: Double?

    private enum CodingKeys: String, CodingKey {
        case baseRoutePoints
        case polygone
        case polyline
        case route
        case points
        case sideTrips
        case sidetrips
        case sideTripPolylines
        case pois
        case pointsOfInterest
        case locations
        case wordpressPosts
        case distance
        case totalDistanceMeters
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        baseRoutePoints =
            try container.decodeIfPresent([RoutePointDTO].self, forKey: .baseRoutePoints)
            ?? container.decodeIfPresent([RoutePointDTO].self, forKey: .polygone)
            ?? container.decodeIfPresent([RoutePointDTO].self, forKey: .polyline)
            ?? container.decodeIfPresent([RoutePointDTO].self, forKey: .route)
            ?? container.decodeIfPresent([RoutePointDTO].self, forKey: .points)

        sideTrips =
            try container.decodeIfPresent([SideTripDTO].self, forKey: .sideTrips)
            ?? container.decodeIfPresent([SideTripDTO].self, forKey: .sidetrips)
            ?? container.decodeIfPresent([SideTripDTO].self, forKey: .sideTripPolylines)

        pois =
            try container.decodeIfPresent([POIDTO].self, forKey: .pois)
            ?? container.decodeIfPresent([POIDTO].self, forKey: .pointsOfInterest)

        markerLocations = try container.decodeIfPresent([MarkerLocationDTO].self, forKey: .locations)
        wordpressPosts = try container.decodeIfPresent([String: [WordPressPostDTO]].self, forKey: .wordpressPosts)

        if let meters = try container.decodeIfPresent(Double.self, forKey: .totalDistanceMeters) {
            totalDistanceMeters = meters
        } else if let kilometers = try container.decodeIfPresent(Double.self, forKey: .distance) {
            totalDistanceMeters = kilometers * 1000
        } else {
            totalDistanceMeters = nil
        }
    }
}

struct ManualTravelDTO: Decodable {
    let id: String?
    let title: String?
    let sourceDeviceId: Int?
    let from: String?
    let to: String?

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case sourceDeviceId
        case source_device_id
        case from
        case to
        case from_date
        case to_date
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        sourceDeviceId = try container.decodeIfPresent(Int.self, forKey: .sourceDeviceId)
            ?? container.decodeIfPresent(Int.self, forKey: .source_device_id)
        from = try container.decodeIfPresent(String.self, forKey: .from)
            ?? container.decodeIfPresent(String.self, forKey: .from_date)
        to = try container.decodeIfPresent(String.self, forKey: .to)
            ?? container.decodeIfPresent(String.self, forKey: .to_date)
    }
}

struct ManualTravelsResponseDTO: Decodable {
    let travels: [ManualTravelDTO]

    init(from decoder: Decoder) throws {
        if let array = try? [ManualTravelDTO](from: decoder) {
            travels = array
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        travels = try container.decodeIfPresent([ManualTravelDTO].self, forKey: .travels) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case travels
    }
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
    let points: [RoutePointDTO]

    init(from decoder: Decoder) throws {
        if let array = try? [RoutePointDTO](from: decoder) {
            points = array
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        points = try container.decodeIfPresent([RoutePointDTO].self, forKey: .points)
            ?? container.decodeIfPresent([RoutePointDTO].self, forKey: .route)
            ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case points
        case route
    }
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
