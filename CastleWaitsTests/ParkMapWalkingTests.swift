import XCTest
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

final class ParkMapWalkingTests: XCTestCase {
    func testCoordinateLookupMatchesTrademarkAndHolidayNames() {
        let indiana = CoordinateCatalog.record(for: "Indiana Jones™ Adventure", park: .disneyland)
        XCTAssertEqual(indiana?.name, "Indiana Jones™ Adventure")
        XCTAssertEqual(indiana?.coordinate.latitude ?? 0, 33.81130552, accuracy: 0.00001)

        let mansion = CoordinateCatalog.coordinate(for: makeRide(name: "Haunted Mansion"))
        let holiday = CoordinateCatalog.coordinate(for: makeRide(name: "Haunted Mansion Holiday"))
        XCTAssertEqual(mansion, holiday)

        let rise = CoordinateCatalog.record(for: "Star Wars: Rise of the Resistance", park: .disneyland)
        XCTAssertNotNil(rise)
        XCTAssertEqual(CoordinateCatalog.record(themeParksEntityID: "9167db1d-e5e7-46da-a07f-ae30a87bc4c4")?.name, "Space Mountain")

        let soarin = CoordinateCatalog.record(for: "Soarin’ Across America", park: .californiaAdventure)
        XCTAssertNotNil(soarin)
        XCTAssertNil(CoordinateCatalog.record(for: "Indiana Jones™ Adventure", park: .californiaAdventure))
    }

    func testLiveThemeParksCoordinatesWinOverTheBundledTable() {
        var ride = makeRide(id: "9167db1d-e5e7-46da-a07f-ae30a87bc4c4", name: "Space Mountain")
        ride.latitude = nil
        ride.longitude = nil
        let live = GeoCoordinate(latitude: 33.8116, longitude: -117.9171)
        let located = CoordinateResolver.attaching([ride], liveByEntityID: [ride.id: live])
        XCTAssertEqual(located[0].latitude ?? 0, 33.8116, accuracy: 0.0000001)
        XCTAssertEqual(located[0].longitude ?? 0, -117.9171, accuracy: 0.0000001)
    }

    func testSampleSnapshotRidesReceiveEntranceCoordinates() throws {
        let snapshot = try XCTUnwrap(
            SampleSnapshot.decode(
                resortLive: try FixtureLoader.data("themeparks-resort-live"),
                qtDL: try FixtureLoader.data("queuetimes-dl"),
                qtDCA: try FixtureLoader.data("queuetimes-dca"),
                dlSched: try FixtureLoader.data("themeparks-dl-schedule"),
                dcaSched: try FixtureLoader.data("themeparks-dca-schedule")
            )
        )
        XCTAssertFalse(snapshot.rides.isEmpty)
        let missing = snapshot.rides.filter { CoordinateCatalog.coordinate(for: $0) == nil }
        XCTAssertTrue(missing.isEmpty, "Missing coordinates: \(missing.map(\.name).joined(separator: ", "))")
        XCTAssertTrue(snapshot.rides.contains(where: { $0.park == .disneyland && $0.coordinate != nil }))
        XCTAssertTrue(snapshot.rides.contains(where: { $0.park == .californiaAdventure && $0.coordinate != nil }))
    }

    func testWalkingTimeUsesPathwayFactorAndParkSpeed() {
        let hub = DisneylandResortGeometry.mainStreetHub
        let space = try! XCTUnwrap(CoordinateCatalog.record(for: "Space Mountain", park: .disneyland)?.coordinate)
        let crow = WalkingEstimator.haversineMeters(from: hub, to: space)
        let pathway = WalkingEstimator.pathwayMeters(from: hub, to: space)
        XCTAssertEqual(pathway, crow * 1.28, accuracy: 0.01)
        XCTAssertGreaterThan(crow, 80)
        XCTAssertLessThan(crow, 250)

        let minutes = WalkingEstimator.walkingMinutes(from: hub, to: space)
        XCTAssertGreaterThanOrEqual(minutes, 1)
        XCTAssertLessThanOrEqual(minutes, 6)
        XCTAssertEqual(WalkingEstimator.formatWalkLabel(from: hub, to: space), "\(minutes) min walk")
    }

    func testOffSiteLabelShowsDistanceInsteadOfWalkMinutes() {
        let home = GeoCoordinate(latitude: 34.0522, longitude: -118.2437) // Los Angeles
        let space = try! XCTUnwrap(CoordinateCatalog.record(for: "Space Mountain", park: .disneyland)?.coordinate)
        XCTAssertFalse(WalkingEstimator.isNearResort(home))
        let label = try! XCTUnwrap(WalkingEstimator.formatWalkLabel(from: home, to: space))
        XCTAssertTrue(label.contains("mi away"), label)
        XCTAssertFalse(label.contains("min walk"))
        XCTAssertEqual(WalkingEstimator.formatDistance(50), "164 ft")
    }

    func testSimulatedParkLocationOverridesGPSAndEnablesWalkingTimes() {
        let home = GeoCoordinate(latitude: 37.7749, longitude: -122.4194)
        XCTAssertTrue(LocationContext.isOffSite(gps: home))
        XCTAssertTrue(LocationContext.shouldOfferSimulation(gps: home, simulated: .off))

        let simulated = LocationContext.effectiveFix(gps: home, simulated: .galaxysEdge)
        XCTAssertEqual(simulated?.isSimulated, true)
        XCTAssertEqual(simulated?.coordinate, DisneylandResortGeometry.galaxysEdge)
        XCTAssertTrue(LocationContext.prefersWalkingTime(fix: simulated))

        let livePark = LocationContext.effectiveFix(
            gps: DisneylandResortGeometry.mainStreetHub,
            simulated: .off
        )
        XCTAssertEqual(livePark?.isSimulated, false)
        XCTAssertTrue(LocationContext.prefersWalkingTime(fix: livePark))
        XCTAssertFalse(LocationContext.isOffSite(gps: DisneylandResortGeometry.buenaVistaStreet))

        let rise = makeRide(name: "Star Wars: Rise of the Resistance")
        let estimate = RideWalkEstimator.estimate(
            ride: rise,
            from: simulated?.coordinate,
            preferWalkingTime: true
        )
        XCTAssertEqual(estimate?.label.contains("min walk"), true)
    }

    func testNearestSortOrdersByWalkMinutes() {
        let rides = [
            makeRide(id: "space", name: "Space Mountain"),
            makeRide(id: "alice", name: "Alice in Wonderland"),
            makeRide(id: "rise", name: "Star Wars: Rise of the Resistance")
        ]
        let sections = RideQuery.apply(
            rides: rides,
            parkFilter: .both,
            statusFilter: .all,
            riderHeight: .all,
            search: "",
            sort: .walkTimeAscending,
            grouping: .none,
            favorites: [],
            walkMinutesByRideID: ["space": 6, "alice": 2, "rise": 11]
        )
        XCTAssertEqual(sections[0].rides.map(\.id), ["alice", "space", "rise"])
    }

    func testNavigationStateStartsUpdatesAndEnds() {
        let ride = makeRide(id: "space", name: "Space Mountain")
        let origin = DisneylandResortGeometry.mainStreetHub
        let destination = try! XCTUnwrap(CoordinateCatalog.coordinate(for: ride))
        let route = WalkingRouteFallback.plan(
            from: origin,
            to: destination,
            rideName: ride.name,
            land: ride.land
        )
        XCTAssertTrue(route.isFallback)
        XCTAssertEqual(route.coordinates.count, 2)
        XCTAssertFalse(route.steps.isEmpty)
        XCTAssertTrue(route.steps[0].instruction.localizedCaseInsensitiveContains("toward"))

        var session = NavigationController.preview(ride: ride, origin: origin, route: route)
        XCTAssertEqual(session.phase, .preview)
        XCTAssertFalse(session.isActive)

        session = NavigationController.start(ride: ride, origin: origin, route: route)
        XCTAssertEqual(session.phase, .active)
        XCTAssertTrue(session.isActive)
        XCTAssertFalse(NavigationController.shouldReroute(session: session, origin: origin))

        let moved = GeoCoordinate(latitude: origin.latitude + 0.0004, longitude: origin.longitude)
        XCTAssertTrue(NavigationController.shouldReroute(session: session, origin: moved))

        session = NavigationController.update(
            session: session,
            origin: destination,
            destination: destination,
            route: route
        )
        XCTAssertEqual(session.phase, .arrived)

        session = NavigationController.end()
        XCTAssertEqual(session.phase, .idle)
        XCTAssertNil(session.rideID)
    }

    func testDisplayStoreSkipsUnchangedRowsAndHoldsUpdatesWhileScrolling() {
        let rides = [makeRide(id: "space", name: "Space Mountain", wait: 40)]
        let sections = [RideSection(id: "all", title: "", rides: rides)]
        let first = RideListDisplayStore.reduce(
            current: .empty,
            nextSections: sections,
            walkLabels: ["space": "4 min walk"],
            showThumbnails: true,
            isScrolling: false
        )
        XCTAssertTrue(first.didPublish)
        XCTAssertEqual(first.snapshot.generation, 1)

        let unchanged = RideListDisplayStore.reduce(
            current: first.snapshot,
            nextSections: sections,
            walkLabels: ["space": "4 min walk"],
            showThumbnails: true,
            isScrolling: false
        )
        XCTAssertFalse(unchanged.didPublish)
        XCTAssertEqual(unchanged.snapshot.generation, 1)

        var refreshed = rides
        refreshed[0].standbyWaitMinutes = 25
        let nextSections = [RideSection(id: "all", title: "", rides: refreshed)]
        let scrolling = RideListDisplayStore.reduce(
            current: first.snapshot,
            nextSections: nextSections,
            walkLabels: ["space": "4 min walk"],
            showThumbnails: true,
            isScrolling: true
        )
        XCTAssertFalse(scrolling.didPublish)
        XCTAssertTrue(scrolling.heldForScroll)
        XCTAssertEqual(scrolling.snapshot.fingerprints.first?.waitMinutes, 40)

        let afterScroll = RideListDisplayStore.reduce(
            current: scrolling.snapshot,
            nextSections: nextSections,
            walkLabels: ["space": "3 min walk"],
            showThumbnails: true,
            isScrolling: false
        )
        XCTAssertTrue(afterScroll.didPublish)
        XCTAssertEqual(afterScroll.snapshot.fingerprints.first?.waitMinutes, 25)
        XCTAssertEqual(afterScroll.snapshot.fingerprints.first?.walkLabel, "3 min walk")
    }

    func testChildrenPayloadDecodesAttractionCoordinates() throws {
        let json = """
        {
          "id": "7340550b-c14d-4def-80bb-acdb51d49a66",
          "name": "Disneyland Park",
          "entityType": "PARK",
          "children": [
            {
              "id": "9167db1d-e5e7-46da-a07f-ae30a87bc4c4",
              "name": "Space Mountain",
              "entityType": "ATTRACTION",
              "location": { "latitude": 33.811548, "longitude": -117.917056 }
            },
            {
              "id": "food",
              "name": "Galactic Grill",
              "entityType": "RESTAURANT",
              "location": { "latitude": 33.81, "longitude": -117.91 }
            }
          ]
        }
        """.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(EntityChildrenResponse.self, from: json)
        let coordinates = ThemeParksMapper.coordinates(from: decoded)
        XCTAssertEqual(coordinates.count, 1)
        XCTAssertEqual(coordinates["9167db1d-e5e7-46da-a07f-ae30a87bc4c4"]?.latitude ?? 0, 33.811548, accuracy: 0.000001)
    }
}
