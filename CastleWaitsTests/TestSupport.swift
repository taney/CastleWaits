import Foundation
import XCTest
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

private final class BundleToken {}

enum FixtureLoader {
    static func data(_ name: String) throws -> Data {
        #if SWIFT_PACKAGE
        let bundle = Bundle.module
        if let url = bundle.url(forResource: name, withExtension: "json", subdirectory: "Fixtures") {
            return try Data(contentsOf: url)
        }
        #endif
        let testBundle = Bundle(for: BundleToken.self)
        if let url = testBundle.url(forResource: name, withExtension: "json", subdirectory: "Fixtures")
            ?? testBundle.url(forResource: name, withExtension: "json") {
            return try Data(contentsOf: url)
        }
        let fallback = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures")
            .appendingPathComponent("\(name).json")
        return try Data(contentsOf: fallback)
    }

    static func decode<T: Decodable>(_ type: T.Type, fixture: String) throws -> T {
        try JSONDecoder().decode(T.self, from: data(fixture))
    }
}

extension XCTestCase {
    func makeRide(
        id: String = "ride-1",
        name: String,
        park: ParkID = .disneyland,
        status: RideStatus = .operating,
        wait: Int? = 15,
        updated: Date? = Date(timeIntervalSince1970: 1_700_000_000),
        height: HeightRequirement? = nil
    ) -> Ride {
        Ride(
            id: id,
            name: name,
            park: park,
            land: LandCatalog.land(for: name, park: park),
            status: status,
            standbyWaitMinutes: wait,
            singleRiderWaitMinutes: nil,
            hasSingleRider: false,
            lightningLane: nil,
            height: height ?? HeightCatalog.requirement(for: name),
            lastUpdated: updated,
            themeParksLastUpdated: updated,
            queueTimesLastUpdated: nil,
            themeParksStatus: status,
            queueTimesIsOpen: nil,
            themeParksWaitMinutes: wait,
            queueTimesWaitMinutes: nil,
            winningSource: .themeParksWiki,
            wikipediaTitle: ImageCatalog.record(for: name)?.wikipediaTitle,
            fallbackImageURL: ImageCatalog.record(for: name)?.fallbackURL
        )
    }
}
