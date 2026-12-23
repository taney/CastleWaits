import XCTest
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

final class HeightAndQueryTests: XCTestCase {
    func testTrademarkNormalizationMatchesHeightCatalog() {
        XCTAssertEqual(NameNormalizer.normalize("Indiana Jones™ Adventure"), "indiana jones adventure")
        XCTAssertEqual(HeightCatalog.requirement(for: "Indiana Jones™ Adventure").minimumInches, 46)
        XCTAssertEqual(HeightCatalog.requirement(for: "Guardians of the Galaxy - Mission: BREAKOUT!").minimumInches, 40)
        XCTAssertEqual(HeightCatalog.requirement(for: "Soarin’ Across America").minimumInches, 40)
        XCTAssertEqual(HeightCatalog.requirement(for: "Chip 'n' Dale's GADGETcoaster").minimumInches, 35)
        XCTAssertEqual(HeightCatalog.requirement(for: "Haunted Mansion Holiday").minimumInches, nil)
        XCTAssertEqual(HeightCatalog.requirement(for: "Incredicoaster").minimumInches, 48)
        XCTAssertEqual(HeightCatalog.requirement(for: "Millennium Falcon: Smugglers Run").minimumInches, 38)
        XCTAssertEqual(HeightCatalog.requirement(for: "Autopia").minimumInches, 32)
        XCTAssertEqual(HeightCatalog.requirement(for: "Pirates of the Caribbean").badge, "Any")
        XCTAssertEqual(HeightCatalog.requirement(for: "Silly Symphony Swings").notes?.contains("48"), true)
    }

    func testSortByNameWaitAndStatus() {
        let rides = [
            makeRide(id: "a", name: "Space Mountain", status: .operating, wait: 50),
            makeRide(id: "b", name: "Alice in Wonderland", status: .operating, wait: 10),
            makeRide(id: "c", name: "Matterhorn Bobsleds", status: .down, wait: nil),
            makeRide(id: "d", name: "Haunted Mansion", status: .closed, wait: nil),
            makeRide(id: "e", name: "Autopia", status: .refurbishment, wait: nil)
        ]

        let byName = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .all, search: "", sort: .nameAscending, grouping: .none, favorites: [])
        XCTAssertEqual(byName[0].rides.map(\.name), [
            "Alice in Wonderland", "Autopia", "Haunted Mansion", "Matterhorn Bobsleds", "Space Mountain"
        ])

        let shortest = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .all, search: "", sort: .waitAscending, grouping: .none, favorites: [])
        XCTAssertEqual(shortest[0].rides.prefix(2).map(\.name), ["Alice in Wonderland", "Space Mountain"])

        let longest = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .all, search: "", sort: .waitDescending, grouping: .none, favorites: [])
        XCTAssertEqual(longest[0].rides.prefix(2).map(\.name), ["Space Mountain", "Alice in Wonderland"])

        let byStatus = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .all, search: "", sort: .status, grouping: .none, favorites: [])
        XCTAssertEqual(byStatus[0].rides.map(\.status), [.operating, .operating, .down, .closed, .refurbishment])
    }

    func testGroupByHeightAcrossBothParks() {
        let rides = [
            makeRide(id: "1", name: "Incredicoaster", park: .californiaAdventure),
            makeRide(id: "2", name: "Indiana Jones™ Adventure", park: .disneyland),
            makeRide(id: "3", name: "Space Mountain", park: .disneyland),
            makeRide(id: "4", name: "Radiator Springs Racers", park: .californiaAdventure),
            makeRide(id: "5", name: "Pirates of the Caribbean", park: .disneyland),
            makeRide(id: "6", name: "Autopia", park: .disneyland)
        ]
        let sections = RideQuery.apply(
            rides: rides,
            parkFilter: .both,
            statusFilter: .all,
            riderHeight: .all,
            search: "",
            sort: .nameAscending,
            grouping: .height,
            favorites: []
        )
        XCTAssertEqual(sections.map(\.title), [
            "Any Height",
            "32\" (81 cm)+",
            "40\" (102 cm)+",
            "46\" (117 cm)+",
            "48\" (122 cm)+"
        ])
        let forty = try! XCTUnwrap(sections.first { $0.title == "40\" (102 cm)+" })
        XCTAssertEqual(Set(forty.rides.map(\.park)), Set([.disneyland, .californiaAdventure]))
    }

    func testRiderHeightFilter() {
        let rides = [
            makeRide(id: "1", name: "Pirates of the Caribbean"),
            makeRide(id: "2", name: "Autopia"),
            makeRide(id: "3", name: "Chip 'n' Dale's GADGETcoaster"),
            makeRide(id: "4", name: "Space Mountain"),
            makeRide(id: "5", name: "Incredicoaster", park: .californiaAdventure)
        ]

        let anyOnly = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .anyHeightOnly, search: "", sort: .nameAscending, grouping: .none, favorites: [])
        XCTAssertEqual(anyOnly[0].rides.map(\.name), ["Pirates of the Caribbean"])

        let upTo32 = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .upTo32, search: "", sort: .nameAscending, grouping: .none, favorites: [])
        XCTAssertEqual(Set(upTo32[0].rides.map(\.name)), Set(["Pirates of the Caribbean", "Autopia"]))

        let upTo40 = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .upTo40, search: "", sort: .nameAscending, grouping: .none, favorites: [])
        XCTAssertFalse(upTo40[0].rides.contains(where: { $0.name == "Incredicoaster" }))
        XCTAssertTrue(upTo40[0].rides.contains(where: { $0.name == "Space Mountain" }))

        let tall = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .inches48Plus, search: "", sort: .nameAscending, grouping: .none, favorites: [])
        XCTAssertEqual(tall[0].rides.count, 5)
    }

    func testSearchByLandAndStatusFilter() {
        let rides = [
            makeRide(id: "1", name: "Space Mountain", status: .operating),
            makeRide(id: "2", name: "Haunted Mansion", status: .closed),
            makeRide(id: "3", name: "Matterhorn Bobsleds", status: .refurbishment)
        ]
        let tomorrowland = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .all, search: "Tomorrowland", sort: .nameAscending, grouping: .none, favorites: [])
        XCTAssertEqual(tomorrowland[0].rides.map(\.name), ["Space Mountain"])

        let refurb = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .refurbishment, riderHeight: .all, search: "", sort: .nameAscending, grouping: .none, favorites: [])
        XCTAssertEqual(refurb[0].rides.map(\.name), ["Matterhorn Bobsleds"])
    }

    func testFavoritesPinToTop() {
        let rides = [
            makeRide(id: "a", name: "Alice in Wonderland", wait: 5),
            makeRide(id: "z", name: "Space Mountain", wait: 50)
        ]
        let sections = RideQuery.apply(rides: rides, parkFilter: .both, statusFilter: .all, riderHeight: .all, search: "", sort: .waitAscending, grouping: .none, favorites: ["z"])
        XCTAssertEqual(sections[0].rides.first?.id, "z")
    }

    func testThemePersistence() {
        let suite = "castlewaits.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)

        XCTAssertEqual(ThemeStore.load(from: defaults), .castleNight)
        ThemeStore.save(.hauntedMansion, to: defaults)
        XCTAssertEqual(ThemeStore.load(from: defaults), .hauntedMansion)
        ThemeStore.save(.tomorrowland, to: defaults)
        XCTAssertEqual(defaults.string(forKey: AppThemeID.storageKey), "tomorrowland")
        XCTAssertEqual(ThemeStore.load(from: defaults), .tomorrowland)

        defaults.removePersistentDomain(forName: suite)
    }

    func testImageCatalogResolvesWikipediaTitles() {
        let space = ImageCatalog.record(for: "Space Mountain")
        XCTAssertEqual(space?.wikipediaTitle, "Space_Mountain_(Disneyland)")
        XCTAssertNotNil(space?.fallbackURL)
        XCTAssertNotNil(ImageCatalog.wikipediaSummaryURL(for: "Space_Mountain_(Disneyland)"))
        XCTAssertEqual(ImageCatalog.record(for: "Indiana Jones™ Adventure")?.wikipediaTitle, "Indiana_Jones_Adventure")
        XCTAssertEqual(ImageCatalog.record(for: "Haunted Mansion Holiday")?.wikipediaTitle, "Haunted_Mansion")
    }
}
