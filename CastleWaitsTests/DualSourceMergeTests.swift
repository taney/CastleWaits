import XCTest
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

final class DualSourceMergeTests: XCTestCase {
    func testPicksNewerQueueTimesWaitAndKeepsThemeParksEnrichment() {
        let older = Date(timeIntervalSince1970: 1_700_000_000)
        let newer = Date(timeIntervalSince1970: 1_700_000_300)

        var themeParks = makeRide(name: "Space Mountain", status: .operating, wait: 50, updated: older)
        themeParks.hasSingleRider = true
        themeParks.singleRiderWaitMinutes = 12
        themeParks.lightningLane = LightningLaneInfo(
            kind: .multiPass,
            state: "AVAILABLE",
            returnStart: older,
            returnEnd: newer,
            priceFormatted: nil
        )

        let queueTimes = QueueTimesRideRecord(
            id: 99,
            name: "Space Mountain",
            park: .disneyland,
            land: "Tomorrowland",
            isOpen: true,
            waitMinutes: 35,
            lastUpdated: newer,
            isSingleRiderListing: false
        )

        let merged = DualSourceMerger.merge(themeParks: themeParks, queueTimes: queueTimes)
        XCTAssertEqual(merged.winningSource, .queueTimes)
        XCTAssertEqual(merged.standbyWaitMinutes, 35)
        XCTAssertEqual(merged.status, .operating)
        XCTAssertTrue(merged.hasSingleRider)
        XCTAssertEqual(merged.singleRiderWaitMinutes, 12)
        XCTAssertEqual(merged.lightningLane?.kind, .multiPass)
        XCTAssertEqual(merged.themeParksLastUpdated, older)
        XCTAssertEqual(merged.queueTimesLastUpdated, newer)
    }

    func testKeepsRefurbishmentEvenWhenQueueTimesIsFresher() {
        let older = Date(timeIntervalSince1970: 1_700_000_000)
        let newer = Date(timeIntervalSince1970: 1_700_000_400)
        let themeParks = makeRide(name: "Matterhorn Bobsleds", status: .refurbishment, wait: nil, updated: older)
        let queueTimes = QueueTimesRideRecord(
            id: 7,
            name: "Matterhorn Bobsleds",
            park: .disneyland,
            land: "Fantasyland",
            isOpen: false,
            waitMinutes: 0,
            lastUpdated: newer,
            isSingleRiderListing: false
        )
        let merged = DualSourceMerger.merge(themeParks: themeParks, queueTimes: queueTimes)
        XCTAssertEqual(merged.status, .refurbishment)
        XCTAssertEqual(merged.winningSource, .themeParksWiki)
        XCTAssertNil(merged.standbyWaitMinutes)
    }

    func testPrefersNewerThemeParksDownStatus() {
        let older = Date(timeIntervalSince1970: 1_700_000_000)
        let newer = Date(timeIntervalSince1970: 1_700_000_500)
        let themeParks = makeRide(name: "Indiana Jones Adventure", status: .down, wait: nil, updated: newer)
        let queueTimes = QueueTimesRideRecord(
            id: 8,
            name: "Indiana Jones™ Adventure",
            park: .disneyland,
            land: "Adventureland",
            isOpen: true,
            waitMinutes: 45,
            lastUpdated: older,
            isSingleRiderListing: false
        )
        let merged = DualSourceMerger.merge(themeParksRides: [themeParks], queueTimesRecords: [queueTimes])
        XCTAssertEqual(merged.count, 1)
        XCTAssertEqual(merged[0].winningSource, .themeParksWiki)
        XCTAssertEqual(merged[0].status, .down)
    }

    func testFallbackWhenOneAPIFails() throws {
        let live = try FixtureLoader.decode(EntityLiveResponse.self, fixture: "themeparks-dl-live")
        let themeParksRides = ThemeParksMapper.rides(from: live)
        XCTAssertFalse(themeParksRides.isEmpty)

        let themeParksOnly = DualSourceMerger.merge(themeParksRides: themeParksRides, queueTimesRecords: [])
        XCTAssertEqual(themeParksOnly.count, themeParksRides.count)
        XCTAssertTrue(themeParksOnly.allSatisfy { $0.winningSource == .themeParksWiki })

        let qt = try FixtureLoader.decode(QueueTimesResponse.self, fixture: "queuetimes-dl")
        let records = QueueTimesMapper.records(from: qt, park: .disneyland)
        let queueTimesOnly = DualSourceMerger.merge(themeParksRides: [], queueTimesRecords: records)
        XCTAssertFalse(queueTimesOnly.isEmpty)
        XCTAssertTrue(queueTimesOnly.allSatisfy { $0.winningSource == .queueTimes })
        XCTAssertFalse(queueTimesOnly.contains(where: { NameNormalizer.isSingleRiderListing($0.name) }))
    }

    func testLiveFixtureMergeMatchesByNormalizedName() throws {
        let live = try FixtureLoader.decode(EntityLiveResponse.self, fixture: "themeparks-dl-live")
        let qt = try FixtureLoader.decode(QueueTimesResponse.self, fixture: "queuetimes-dl")
        let merged = DualSourceMerger.merge(
            themeParksRides: ThemeParksMapper.rides(from: live),
            queueTimesRecords: QueueTimesMapper.records(from: qt, park: .disneyland)
        )
        let indiana = try XCTUnwrap(merged.first { NameNormalizer.normalize($0.name).contains("indiana jones") })
        XCTAssertNotNil(indiana.themeParksLastUpdated)
        XCTAssertNotNil(indiana.queueTimesLastUpdated)
        XCTAssertEqual(indiana.land, "Adventureland")
        XCTAssertEqual(indiana.height.minimumInches, 46)
    }
}
