import Foundation

enum NavigationPhase: String, Hashable, Sendable {
    case idle
    case preview
    case active
    case arrived
}

struct WalkingStep: Hashable, Sendable, Identifiable {
    var id: String
    var instruction: String
    var distanceMeters: Double
}

struct WalkingRoutePlan: Hashable, Sendable {
    var coordinates: [GeoCoordinate]
    var distanceMeters: Double
    var expectedTravelTime: TimeInterval
    var steps: [WalkingStep]
    var isFallback: Bool

    var walkingMinutes: Int {
        WalkingEstimator.walkingMinutes(distanceMeters: distanceMeters)
    }
}

enum WalkingRouteFallback {
    static func plan(
        from origin: GeoCoordinate,
        to destination: GeoCoordinate,
        rideName: String,
        land: String
    ) -> WalkingRoutePlan {
        let pathway = WalkingEstimator.pathwayMeters(from: origin, to: destination)
        let bearing = WalkingEstimator.bearingDegrees(from: origin, to: destination)
        let compass = WalkingEstimator.compassDirection(bearingDegrees: bearing)
        let landHint = land.isEmpty ? "the attraction entrance" : land
        let steps = [
            WalkingStep(
                id: "depart",
                instruction: "Head \(compass) toward \(landHint).",
                distanceMeters: pathway * 0.35
            ),
            WalkingStep(
                id: "pathway",
                instruction: "Follow park pathways toward \(rideName).",
                distanceMeters: pathway * 0.5
            ),
            WalkingStep(
                id: "arrive",
                instruction: "Arrive at the \(rideName) entrance.",
                distanceMeters: pathway * 0.15
            )
        ]
        return WalkingRoutePlan(
            coordinates: [origin, destination],
            distanceMeters: pathway,
            expectedTravelTime: WalkingEstimator.walkingSeconds(distanceMeters: pathway),
            steps: steps,
            isFallback: true
        )
    }
}

struct NavigationSession: Hashable, Sendable {
    var rideID: String?
    var rideName: String?
    var phase: NavigationPhase
    var route: WalkingRoutePlan?
    var lastOrigin: GeoCoordinate?

    static let idle = NavigationSession(
        rideID: nil,
        rideName: nil,
        phase: .idle,
        route: nil,
        lastOrigin: nil
    )

    var isActive: Bool { phase == .active || phase == .arrived }
    var isNavigating: Bool { phase == .preview || phase == .active || phase == .arrived }
}

enum NavigationController {
    static let arrivalRadiusMeters: Double = 28
    static let rerouteDistanceMeters: Double = 18

    static func preview(ride: Ride, origin: GeoCoordinate?, route: WalkingRoutePlan?) -> NavigationSession {
        NavigationSession(
            rideID: ride.id,
            rideName: ride.name,
            phase: .preview,
            route: route,
            lastOrigin: origin
        )
    }

    static func start(ride: Ride, origin: GeoCoordinate?, route: WalkingRoutePlan?) -> NavigationSession {
        var session = preview(ride: ride, origin: origin, route: route)
        session.phase = .active
        if let origin, let destination = CoordinateCatalog.coordinate(for: ride),
           WalkingEstimator.haversineMeters(from: origin, to: destination) <= arrivalRadiusMeters {
            session.phase = .arrived
        }
        return session
    }

    static func end() -> NavigationSession { .idle }

    static func update(
        session: NavigationSession,
        origin: GeoCoordinate?,
        destination: GeoCoordinate?,
        route: WalkingRoutePlan?
    ) -> NavigationSession {
        guard session.phase == .active || session.phase == .preview || session.phase == .arrived else {
            return session
        }
        var next = session
        if let route {
            next.route = route
        }
        next.lastOrigin = origin ?? session.lastOrigin
        if session.phase == .active,
           let origin, let destination,
           WalkingEstimator.haversineMeters(from: origin, to: destination) <= arrivalRadiusMeters {
            next.phase = .arrived
        }
        return next
    }

    static func shouldReroute(session: NavigationSession, origin: GeoCoordinate?) -> Bool {
        guard session.phase == .active, let origin, let last = session.lastOrigin else {
            return session.phase == .active && session.route == nil
        }
        return WalkingEstimator.haversineMeters(from: last, to: origin) >= rerouteDistanceMeters
    }
}
