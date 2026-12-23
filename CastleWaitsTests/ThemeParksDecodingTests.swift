import XCTest
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

final class ThemeParksDecodingTests: XCTestCase {
    func testDecodeDisneylandLiveStatusesAndQueues() throws {
        let live = try FixtureLoader.decode(EntityLiveResponse.self, fixture: "themeparks-dl-live")
        XCTAssertEqual(live.entityType, "PARK")
        XCTAssertFalse(live.liveData.isEmpty)

        let rides = ThemeParksMapper.rides(from: live)
        XCTAssertFalse(rides.isEmpty)
        XCTAssertTrue(rides.allSatisfy { $0.park == .disneyland })

        let statuses = Set(rides.map(\.status))
        XCTAssertTrue(statuses.contains(.operating))
        XCTAssertTrue(statuses.contains(.closed) || statuses.contains(.down))

        if let thunder = rides.first(where: { NameNormalizer.normalize($0.name).contains("big thunder") }) {
            XCTAssertEqual(thunder.status, .operating)
            XCTAssertNotNil(thunder.standbyWaitMinutes)
            XCTAssertEqual(thunder.height.minimumInches, 40)
        }

        let withSingleRider = rides.filter(\.hasSingleRider)
        XCTAssertFalse(withSingleRider.isEmpty)

        let withLightning = rides.filter { $0.lightningLane != nil }
        XCTAssertFalse(withLightning.isEmpty)
    }

    func testDecodeDCALiveAndPaidLightningLane() throws {
        let live = try FixtureLoader.decode(EntityLiveResponse.self, fixture: "themeparks-dca-live")
        let rides = ThemeParksMapper.rides(from: live)
        XCTAssertTrue(rides.allSatisfy { $0.park == .californiaAdventure })
        XCTAssertTrue(rides.contains(where: { NameNormalizer.normalize($0.name).contains("incredicoaster") }))

        if let racers = rides.first(where: { NameNormalizer.normalize($0.name).contains("radiator springs racers") }) {
            XCTAssertEqual(racers.lightningLane?.kind, .individual)
            XCTAssertNotNil(racers.lightningLane?.priceFormatted)
            XCTAssertTrue(racers.hasSingleRider)
        }
    }

    func testDecodeAllCanonicalStatusesIncludingRefurbishment() throws {
        let json = """
        {
          "id": "park",
          "name": "Disneyland Park",
          "entityType": "PARK",
          "timezone": "America/Los_Angeles",
          "liveData": [
            {
              "id": "1",
              "name": "Space Mountain",
              "entityType": "ATTRACTION",
              "parkId": "7340550b-c14d-4def-80bb-acdb51d49a66",
              "status": "OPERATING",
              "lastUpdated": "2026-12-23T06:00:00.000Z",
              "queue": {
                "STANDBY": { "waitTime": 50 },
                "SINGLE_RIDER": { "waitTime": 10 },
                "RETURN_TIME": {
                  "state": "AVAILABLE",
                  "returnStart": "2026-12-22T23:15:00-08:00",
                  "returnEnd": "2026-12-23T00:15:00-08:00"
                }
              }
            },
            {
              "id": "2",
              "name": "Indiana Jones Adventure",
              "entityType": "ATTRACTION",
              "parkId": "7340550b-c14d-4def-80bb-acdb51d49a66",
              "status": "DOWN",
              "lastUpdated": "2026-12-23T06:01:00.000Z",
              "queue": { "STANDBY": { "waitTime": null } }
            },
            {
              "id": "3",
              "name": "Haunted Mansion",
              "entityType": "ATTRACTION",
              "parkId": "7340550b-c14d-4def-80bb-acdb51d49a66",
              "status": "CLOSED",
              "lastUpdated": "2026-12-23T06:02:00.000Z"
            },
            {
              "id": "4",
              "name": "Matterhorn Bobsleds",
              "entityType": "ATTRACTION",
              "parkId": "7340550b-c14d-4def-80bb-acdb51d49a66",
              "status": "REFURBISHMENT",
              "lastUpdated": "2026-12-23T06:03:00.000Z"
            },
            {
              "id": "5",
              "name": "Star Wars: Rise of the Resistance",
              "entityType": "ATTRACTION",
              "parkId": "7340550b-c14d-4def-80bb-acdb51d49a66",
              "status": "OPERATING",
              "lastUpdated": "2026-12-23T06:04:00.000Z",
              "queue": {
                "STANDBY": { "waitTime": 80 },
                "PAID_RETURN_TIME": {
                  "state": "AVAILABLE",
                  "returnStart": "2026-12-22T19:05:00-08:00",
                  "returnEnd": "2026-12-22T20:05:00-08:00",
                  "price": { "amount": 3600, "currency": "USD", "formatted": "$36.00" }
                }
              }
            }
          ]
        }
        """.data(using: .utf8)!

        let live = try JSONDecoder().decode(EntityLiveResponse.self, from: json)
        let rides = ThemeParksMapper.rides(from: live)
        XCTAssertEqual(rides.map(\.status), [.operating, .down, .closed, .refurbishment, .operating])

        let space = try XCTUnwrap(rides.first { $0.name == "Space Mountain" })
        XCTAssertEqual(space.standbyWaitMinutes, 50)
        XCTAssertEqual(space.singleRiderWaitMinutes, 10)
        XCTAssertTrue(space.hasSingleRider)
        XCTAssertEqual(space.lightningLane?.kind, .multiPass)
        XCTAssertEqual(space.lightningLane?.state, "AVAILABLE")
        XCTAssertNotNil(space.lightningLane?.returnStart)

        let rise = try XCTUnwrap(rides.first { $0.name.contains("Rise of the Resistance") })
        XCTAssertEqual(rise.lightningLane?.kind, .individual)
        XCTAssertEqual(rise.lightningLane?.priceFormatted, "$36.00")
    }

    func testDecodeScheduleAndDestinations() throws {
        let destinations = try FixtureLoader.decode(DestinationsResponse.self, fixture: "themeparks-destinations")
        let resolved = try XCTUnwrap(ThemeParksMapper.resolveDisneyland(from: destinations))
        XCTAssertEqual(resolved.destinationID, ThemeParksIDs.resortDestination)
        XCTAssertEqual(resolved.parks[.disneyland], ThemeParksIDs.disneylandPark)
        XCTAssertEqual(resolved.parks[.californiaAdventure], ThemeParksIDs.californiaAdventure)

        let schedule = try FixtureLoader.decode(EntityScheduleResponse.self, fixture: "themeparks-dl-schedule")
        let hours = try XCTUnwrap(ThemeParksMapper.hours(from: schedule, park: .disneyland, on: schedule.schedule[0].date))
        XCTAssertNotNil(hours.openingTime)
        XCTAssertNotNil(hours.closingTime)
    }

    func testDecodeQueueTimesFeed() throws {
        let dl = try FixtureLoader.decode(QueueTimesResponse.self, fixture: "queuetimes-dl")
        let records = QueueTimesMapper.records(from: dl, park: .disneyland)
        XCTAssertFalse(records.isEmpty)
        XCTAssertTrue(records.contains(where: { $0.land == "Adventureland" }))
        XCTAssertTrue(records.contains(where: { $0.isSingleRiderListing }))
        XCTAssertNotNil(records.first?.lastUpdated)
    }
}
