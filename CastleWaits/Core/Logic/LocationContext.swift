import Foundation

enum SimulatedParkAnchor: String, CaseIterable, Identifiable, Hashable, Sendable {
    case off
    case mainStreetHub
    case galaxysEdge
    case buenaVistaStreet

    var id: String { rawValue }

    var title: String {
        switch self {
        case .off: return "Live GPS"
        case .mainStreetHub: return "Main Street Hub"
        case .galaxysEdge: return "Star Wars: Galaxy's Edge"
        case .buenaVistaStreet: return "Buena Vista Street"
        }
    }

    var coordinate: GeoCoordinate? {
        switch self {
        case .off: return nil
        case .mainStreetHub: return DisneylandResortGeometry.mainStreetHub
        case .galaxysEdge: return DisneylandResortGeometry.galaxysEdge
        case .buenaVistaStreet: return DisneylandResortGeometry.buenaVistaStreet
        }
    }
}

struct LocationFix: Hashable, Sendable {
    var coordinate: GeoCoordinate
    var isSimulated: Bool
    var sourceTitle: String
    var headingDegrees: Double?
}

enum LocationContext {
    static func effectiveFix(
        gps: GeoCoordinate?,
        headingDegrees: Double? = nil,
        simulated: SimulatedParkAnchor
    ) -> LocationFix? {
        if let simulatedCoordinate = simulated.coordinate {
            return LocationFix(
                coordinate: simulatedCoordinate,
                isSimulated: true,
                sourceTitle: simulated.title,
                headingDegrees: headingDegrees
            )
        }
        guard let gps, gps.isValid else { return nil }
        return LocationFix(
            coordinate: gps,
            isSimulated: false,
            sourceTitle: "Live GPS",
            headingDegrees: headingDegrees
        )
    }

    static func isOffSite(gps: GeoCoordinate?) -> Bool {
        guard let gps, gps.isValid else { return true }
        return !WalkingEstimator.isNearResort(gps)
    }

    static func shouldOfferSimulation(gps: GeoCoordinate?, simulated: SimulatedParkAnchor) -> Bool {
        simulated != .off || isOffSite(gps: gps)
    }

    /// Walking ETAs are park-realistic when the guest is near the resort or a simulated pin is active.
    static func prefersWalkingTime(fix: LocationFix?) -> Bool {
        guard let fix else { return false }
        return fix.isSimulated || WalkingEstimator.isNearResort(fix.coordinate)
    }
}
