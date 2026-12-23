import XCTest
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

final class LayoutSelectionVersionTests: XCTestCase {
    func testWideLayoutBreakpointAndColumnCounts() {
        XCTAssertFalse(AdaptiveLayout.isWide(width: 390))
        XCTAssertFalse(AdaptiveLayout.isWide(width: 599))
        XCTAssertTrue(AdaptiveLayout.isWide(width: 600))
        XCTAssertTrue(AdaptiveLayout.isWide(width: 844))

        XCTAssertEqual(AdaptiveLayout.columnCount(forWidth: 390), 1)
        XCTAssertEqual(AdaptiveLayout.columnCount(forWidth: 599), 1)
        XCTAssertEqual(AdaptiveLayout.columnCount(forWidth: 600), 2)
        XCTAssertEqual(AdaptiveLayout.columnCount(forWidth: 844), 2)
        XCTAssertEqual(AdaptiveLayout.columnCount(forWidth: 1099), 2)
        XCTAssertEqual(AdaptiveLayout.columnCount(forWidth: 1100), 3)
    }

    func testDuoInnerScreenShowsAFullRideBoard() {
        let visible = AdaptiveLayout.estimatedVisibleRideCount(width: 884, height: 700)
        XCTAssertGreaterThanOrEqual(visible, 10)
        XCTAssertLessThanOrEqual(visible, 18)

        let folded = AdaptiveLayout.estimatedVisibleRideCount(width: 390, height: 844)
        XCTAssertGreaterThanOrEqual(folded, 5)
        XCTAssertEqual(AdaptiveLayout.columnCount(forWidth: 390), 1)
    }

    func testSelectingARideResolvesTheLatestSnapshotCopy() {
        let original = makeRide(id: "dl-space", name: "Space Mountain", wait: 45)
        var refreshed = original
        refreshed.standbyWaitMinutes = 20
        refreshed.status = .operating

        XCTAssertEqual(RideSelection.ride(id: "dl-space", in: [original])?.name, "Space Mountain")
        XCTAssertNil(RideSelection.ride(id: nil, in: [original]))
        XCTAssertNil(RideSelection.ride(id: "missing", in: [original]))
        XCTAssertEqual(RideSelection.resolved(original, in: [refreshed]).standbyWaitMinutes, 20)
        XCTAssertEqual(RideSelection.resolved(original, in: []).id, original.id)
    }

    func testVersionDisplayReadsMarketingVersionAndBuild() {
        XCTAssertEqual(AppVersion.display(shortVersion: "1.0.1", build: "3"), "v1.0.1 (3)")
        XCTAssertEqual(AppVersion.display(shortVersion: "1.0.1", build: "12"), "v1.0.1 (12)")
        XCTAssertEqual(AppVersion.display(shortVersion: " 1.0.1 ", build: " 4 "), "v1.0.1 (4)")
        XCTAssertEqual(AppVersion.display(shortVersion: nil, build: nil), "v1.1.0 (11)")
        XCTAssertEqual(AppVersion.display(shortVersion: "", build: ""), "v1.1.0 (11)")
        XCTAssertEqual(AppVersion.display(shortVersion: "1.1.0", build: "11"), "v1.1.0 (11)")
        XCTAssertFalse(AppVersion.display(shortVersion: "1.0.1", build: "3").contains("v1.0 ("))
    }
}
