import Foundation

struct TravelsRequestDTO: Encodable {
    let deviceId: Int?
    let from: String?
    let to: String?
}

struct SettingsResponseDTO: Decodable {
    let defaultDeviceId: Int?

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
        defaultDeviceId =
            Self.decodeInt(forKeys: [
                "defaultDeviceId",
                "default_device_id",
                "traccarDeviceId",
                "traccar_device_id",
                "deviceId",
                "device_id",
                "selectedDeviceId",
                "selected_device_id"
            ], from: container)
            ?? Self.decodeNested(forKeys: ["settings", "data", "result"], from: container)
    }

    private static func decodeNested(
        forKeys keys: [String],
        from container: KeyedDecodingContainer<DynamicCodingKey>
    ) -> Int? {
        for key in keys {
            guard let codingKey = DynamicCodingKey(stringValue: key) else { continue }
            if let nested = try? container.decodeIfPresent(SettingsResponseDTO.self, forKey: codingKey) {
                if let value = nested.defaultDeviceId {
                    return value
                }
            }
        }
        return nil
    }

    private static func decodeInt(
        forKeys keys: [String],
        from container: KeyedDecodingContainer<DynamicCodingKey>
    ) -> Int? {
        for key in keys {
            guard let codingKey = DynamicCodingKey(stringValue: key) else { continue }

            if let intValue = try? container.decodeIfPresent(Int.self, forKey: codingKey) {
                return intValue
            }
            if let stringValue = try? container.decodeIfPresent(String.self, forKey: codingKey),
               let intValue = Int(stringValue) {
                return intValue
            }
        }
        return nil
    }
}

struct TravelDTO: Decodable {
    let id: String?
    let title: String?
    let source: String?
    let deviceId: Int?
    let from: String?
    let to: String?
    let distanceMeters: Double?

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case source
        case travelSource
        case deviceId
        case sourceDeviceId
        case source_device_id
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
        source = try container.decodeIfPresent(String.self, forKey: .source)
            ?? container.decodeIfPresent(String.self, forKey: .travelSource)
        deviceId = try container.decodeIfPresent(Int.self, forKey: .deviceId)
            ?? container.decodeIfPresent(Int.self, forKey: .sourceDeviceId)
            ?? container.decodeIfPresent(Int.self, forKey: .source_device_id)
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
    let travelSource: String?
    let travelId: String?

    init(
        deviceId: Int,
        from: String,
        to: String,
        selectedTravelIds: [String],
        travelSource: String? = nil,
        travelId: String? = nil
    ) {
        self.deviceId = deviceId
        self.from = from
        self.to = to
        self.selectedTravelIds = selectedTravelIds
        self.travelSource = travelSource
        self.travelId = travelId
    }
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
    let title: String?

    private struct RenderedValue: Decodable {
        let rendered: String?
    }

    private enum CodingKeys: String, CodingKey {
        case link
        case title
        case name
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        link = (try? container.decodeIfPresent(String.self, forKey: .link)) ?? nil

        if let renderedTitle = (try? container.decodeIfPresent(RenderedValue.self, forKey: .title))?
            .rendered?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !renderedTitle.isEmpty {
            title = renderedTitle.htmlDecoded.trimmingCharacters(in: .whitespacesAndNewlines)
            return
        }

        if let plainTitle = (try? container.decodeIfPresent(String.self, forKey: .title))?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !plainTitle.isEmpty {
            title = plainTitle.htmlDecoded.trimmingCharacters(in: .whitespacesAndNewlines)
            return
        }

        if let name = (try? container.decodeIfPresent(String.self, forKey: .name))?
            .trimmingCharacters(in: .whitespacesAndNewlines),
           !name.isEmpty {
            title = name.htmlDecoded.trimmingCharacters(in: .whitespacesAndNewlines)
            return
        }

        title = nil
    }
}

private extension String {
    var htmlDecoded: String {
        var result = self

        let namedEntities: [String: String] = [
            "&amp;": "&",
            "&quot;": "\"",
            "&#039;": "'",
            "&apos;": "'",
            "&lt;": "<",
            "&gt;": ">",
            "&nbsp;": " ",
            "&ndash;": "–",
            "&mdash;": "—",
            "&hellip;": "…"
        ]

        for (entity, character) in namedEntities {
            result = result.replacingOccurrences(of: entity, with: character)
        }

        let pattern = "&#(x?[0-9A-Fa-f]+);"
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return result
        }

        let nsResult = result as NSString
        let matches = regex.matches(in: result, range: NSRange(location: 0, length: nsResult.length)).reversed()
        var mutable = result

        for match in matches {
            guard match.numberOfRanges > 1 else { continue }
            let token = nsResult.substring(with: match.range(at: 1))
            let scalarValue: UInt32?
            if token.lowercased().hasPrefix("x") {
                scalarValue = UInt32(token.dropFirst(), radix: 16)
            } else {
                scalarValue = UInt32(token, radix: 10)
            }
            guard let value = scalarValue, let scalar = UnicodeScalar(value) else { continue }
            let replacement = String(Character(scalar))
            if let range = Range(match.range, in: mutable) {
                mutable.replaceSubrange(range, with: replacement)
            }
        }

        return mutable
    }
}

struct WordPressPostsResponseDTO: Decodable {
    let posts: [WordPressPostDTO]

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
        if let array = try? [WordPressPostDTO](from: decoder) {
            posts = array
            return
        }

        let dynamicContainer = try decoder.container(keyedBy: DynamicCodingKey.self)

        for key in ["posts", "items", "data", "results"] {
            guard let codingKey = DynamicCodingKey(stringValue: key) else {
                continue
            }
            if let array = try? dynamicContainer.decodeIfPresent([WordPressPostDTO].self, forKey: codingKey) {
                posts = array
                return
            }
        }

        if let dictionary = try? [String: [WordPressPostDTO]](from: decoder) {
            posts = dictionary.values.flatMap { $0 }
            return
        }

        posts = []
    }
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

struct ManualPOIDTO: Decodable {
    let id: String?
    let key: String?
    let latitude: Double?
    let longitude: Double?
    let title: String?
    let address: String?
    let timestamp: String?
    let createdAt: String?
    let deviceId: Int?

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
        id = Self.decodeString(forKeys: ["id"], from: container)
        key = Self.decodeString(forKeys: ["poi_key", "key"], from: container)
        latitude = Self.decodeDouble(forKeys: ["latitude", "lat"], from: container)
        longitude = Self.decodeDouble(forKeys: ["longitude", "lng", "lon"], from: container)
        title = Self.decodeString(forKeys: ["title", "name", "label"], from: container)
        address = Self.decodeString(forKeys: ["address"], from: container)
        timestamp = Self.decodeString(forKeys: ["timestamp"], from: container)
        createdAt = Self.decodeString(forKeys: ["created_at"], from: container)
        deviceId = Self.decodeInt(forKeys: ["device_id", "deviceId"], from: container)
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
                // Fall through to alternate scalar types.
            }

            do {
                if let intValue = try container.decodeIfPresent(Int.self, forKey: codingKey) {
                    return String(intValue)
                }
            } catch {
                // Fall through to next key.
            }

            do {
                if let doubleValue = try container.decodeIfPresent(Double.self, forKey: codingKey) {
                    return String(doubleValue)
                }
            } catch {
                // Fall through to next key.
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
                // Fall through to string decoding.
            }

            do {
                if let stringValue = try container.decodeIfPresent(String.self, forKey: codingKey),
                   let value = Double(stringValue) {
                    return value
                }
            } catch {
                // Fall through to next key.
            }
        }
        return nil
    }

    private static func decodeInt(
        forKeys keys: [String],
        from container: KeyedDecodingContainer<DynamicCodingKey>
    ) -> Int? {
        for key in keys {
            guard let codingKey = DynamicCodingKey(stringValue: key) else {
                continue
            }
            do {
                if let value = try container.decodeIfPresent(Int.self, forKey: codingKey) {
                    return value
                }
            } catch {
                // Fall through to string decoding.
            }

            do {
                if let stringValue = try container.decodeIfPresent(String.self, forKey: codingKey),
                   let value = Int(stringValue) {
                    return value
                }
            } catch {
                // Fall through to next key.
            }
        }
        return nil
    }
}

struct ManualPOIsResponseDTO: Decodable {
    let success: Bool?
    let pois: [ManualPOIDTO]

    init(from decoder: Decoder) throws {
        if let array = try? [ManualPOIDTO](from: decoder) {
            success = nil
            pois = array
            return
        }

        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = try container.decodeIfPresent(Bool.self, forKey: .success)
        pois = try container.decodeIfPresent([ManualPOIDTO].self, forKey: .pois) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case success
        case pois
    }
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
