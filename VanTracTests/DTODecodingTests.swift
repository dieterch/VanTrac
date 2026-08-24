import Foundation
import Testing
@testable import VanTrac

@Suite("DTO decoding")
struct DTODecodingTests {
    @Test("TravelsResponseDTO decodes raw array payload with von/bis keys")
    func decodeTravelsArrayPayload() throws {
        let json = """
        [
          {
            "id": "a1",
            "title": "Trip",
            "deviceId": 2,
            "von": "2019-05-18T08:32:12.000+0000",
            "bis": "2019-05-20T10:25:54.000+0000",
            "distance": 385.5
          }
        ]
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(TravelsResponseDTO.self, from: json)
        #expect(decoded.travels.count == 1)
        #expect(decoded.travels.first?.from == "2019-05-18T08:32:12.000+0000")
        #expect(decoded.travels.first?.to == "2019-05-20T10:25:54.000+0000")
        #expect(decoded.travels.first?.distanceMeters == 385.5)
    }

    @Test("TravelsResponseDTO preserves manual travel identity and date aliases")
    func decodeManualTravelFromTravelsPayload() throws {
        let json = """
        {
          "travels": [
            {
              "id": "manual-istra",
              "title": "2026R Istra Premium Camping",
              "source": "manual",
              "sourceDeviceId": 7,
              "von": "2026-06-01T08:00:00.000+0000",
              "bis": "2026-06-02T09:30:00.000+0000"
            }
          ]
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(TravelsResponseDTO.self, from: json)
        let travel = try #require(decoded.travels.first)

        #expect(travel.id == "manual-istra")
        #expect(travel.title == "2026R Istra Premium Camping")
        #expect(travel.source == "manual")
        #expect(travel.deviceId == 7)
        #expect(travel.from == "2026-06-01T08:00:00.000+0000")
        #expect(travel.to == "2026-06-02T09:30:00.000+0000")
    }

    @Test("PlotMapsResponseDTO decodes polygone and converts distance km->m")
    func decodePlotMapsPayload() throws {
        let json = """
        {
          "distance": 386.0,
          "polygone": [
            { "lat": 47.1, "lng": 11.2, "timestamp": "2019-05-18T08:32:12.000+00:00" },
            { "lat": 47.2, "lng": 11.3, "timestamp": "2019-05-18T08:33:12.000+00:00" }
          ],
          "locations": [
            {
              "id": "start",
              "key": "loc-start",
              "label": "Start",
              "lat": 47.1,
              "lng": 11.2,
              "wordpressPosts": [
                { "link": "https://example.com/post-inline" }
              ]
            },
            { "name": "Fuel", "latitude": "47.15", "longitude": "11.25" }
          ],
          "wordpressPosts": {
            "loc-start": [
              { "link": "https://example.com/post-a" }
            ]
          }
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(PlotMapsResponseDTO.self, from: json)
        #expect(decoded.baseRoutePoints?.count == 2)
        #expect(decoded.totalDistanceMeters == 386000.0)
        #expect(decoded.markerLocations?.count == 2)
        #expect(decoded.markerLocations?.first?.title == "Start")
        #expect(decoded.markerLocations?.first?.key == "loc-start")
        #expect(decoded.markerLocations?.first?.wordpressPosts?.first?.link == "https://example.com/post-inline")
        #expect(decoded.markerLocations?.last?.latitude == 47.15)
        #expect(decoded.wordpressPosts?["loc-start"]?.first?.link == "https://example.com/post-a")
    }

    @Test("ManualTravelsResponseDTO decodes array with source_device_id/from_date")
    func decodeManualTravelsPayload() throws {
        let json = """
        [
          {
            "id": "m1",
            "title": "Manual",
            "source_device_id": 2,
            "from_date": "2019-05-18T08:32:12.000+0000",
            "to_date": "2019-05-20T10:25:54.000+0000"
          }
        ]
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(ManualTravelsResponseDTO.self, from: json)
        #expect(decoded.travels.count == 1)
        #expect(decoded.travels.first?.sourceDeviceId == 2)
        #expect(decoded.travels.first?.from == "2019-05-18T08:32:12.000+0000")
    }

    @Test("ManualPOIsResponseDTO decodes poi_key with numeric id")
    func decodeManualPOIsPayload() throws {
        let json = """
        {
          "success": true,
          "pois": [
            {
              "id": 1,
              "poi_key": "marker507989M11075",
              "latitude": 50.798937162772965,
              "longitude": -1.1075592041015625,
              "address": "Portsmouth"
            }
          ]
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(ManualPOIsResponseDTO.self, from: json)
        #expect(decoded.success == true)
        #expect(decoded.pois.count == 1)
        #expect(decoded.pois.first?.id == "1")
        #expect(decoded.pois.first?.key == "marker507989M11075")
        #expect(decoded.pois.first?.latitude == 50.798937162772965)
    }
}
