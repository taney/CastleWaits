import Foundation

enum WalkingEstimator {
    /// Typical in-park walking speed.
    static let walkingSpeedMetersPerSecond: Double = 1.25
    /// Pathway factor so estimates follow walkways instead of crow-flies distance.
    static let walkwayFactor: Double = 1.28
    static let earthRadiusMeters: Double = 6_371_000

    static func haversineMeters(from start: GeoCoordinate, to end: GeoCoordinate) -> Double {
        let lat1 = start.latitude * .pi / 180
        let lat2 = end.latitude * .pi / 180
        let dLat = (end.latitude - start.latitude) * .pi / 180
        let dLon = (end.longitude - start.longitude) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(max(0, 1 - a)))
        return earthRadiusMeters * c
    }

    static func pathwayMeters(from start: GeoCoordinate, to end: GeoCoordinate) -> Double {
        haversineMeters(from: start, to: end) * walkwayFactor
    }

    static func walkingSeconds(distanceMeters: Double) -> TimeInterval {
        guard distanceMeters > 0 else { return 0 }
        return distanceMeters / walkingSpeedMetersPerSecond
    }

    static func walkingMinutes(distanceMeters: Double) -> Int {
        let seconds = walkingSeconds(distanceMeters: distanceMeters)
        if seconds <= 0 { return 0 }
        return max(1, Int((seconds / 60).rounded()))
    }

    static func walkingMinutes(from start: GeoCoordinate, to end: GeoCoordinate) -> Int {
        walkingMinutes(distanceMeters: pathwayMeters(from: start, to: end))
    }

    static func isNearResort(_ coordinate: GeoCoordinate) -> Bool {
        haversineMeters(from: coordinate, to: DisneylandResortGeometry.center)
            <= DisneylandResortGeometry.nearResortRadiusMeters
    }

    static func bearingDegrees(from start: GeoCoordinate, to end: GeoCoordinate) -> Double {
        let lat1 = start.latitude * .pi / 180
        let lat2 = end.latitude * .pi / 180
        let dLon = (end.longitude - start.longitude) * .pi / 180
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        let theta = atan2(y, x) * 180 / .pi
        return (theta + 360).truncatingRemainder(dividingBy: 360)
    }

    static func compassDirection(bearingDegrees: Double) -> String {
        let directions = ["north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"]
        let index = Int((bearingDegrees + 22.5) / 45.0) % 8
        return directions[index]
    }

    static func formatDistance(_ meters: Double) -> String {
        if meters < 160.934 {
            let feet = meters * 3.28084
            return "\(Int(feet.rounded())) ft"
        }
        let miles = meters / 1609.344
        if miles < 10 {
            return String(format: "%.1f mi", miles)
        }
        return "\(Int(miles.rounded())) mi"
    }

    /// In or near the resort, show a walking ETA. Farther away, show distance.
    static func formatWalkLabel(
        from origin: GeoCoordinate?,
        to destination: GeoCoordinate?,
        preferWalkingTime: Bool? = nil
    ) -> String? {
        guard let origin, let destination else { return nil }
        let crow = haversineMeters(from: origin, to: destination)
        let near = preferWalkingTime ?? isNearResort(origin)
        if near {
            let minutes = walkingMinutes(from: origin, to: destination)
            if minutes <= 1, crow < 40 {
                return "1 min walk"
            }
            return "\(minutes) min walk"
        }
        return "\(formatDistance(crow)) away"
    }
}

struct RideWalkEstimate: Hashable, Sendable {
    var rideID: String
    var distanceMeters: Double
    var walkingMinutes: Int
    var label: String
    var isNearResort: Bool
}

enum RideWalkEstimator {
    static func estimate(
        ride: Ride,
        from origin: GeoCoordinate?,
        preferWalkingTime: Bool? = nil
    ) -> RideWalkEstimate? {
        guard let origin, let destination = CoordinateCatalog.coordinate(for: ride) else { return nil }
        let pathway = WalkingEstimator.pathwayMeters(from: origin, to: destination)
        let crow = WalkingEstimator.haversineMeters(from: origin, to: destination)
        let near = preferWalkingTime ?? WalkingEstimator.isNearResort(origin)
        guard let label = WalkingEstimator.formatWalkLabel(from: origin, to: destination, preferWalkingTime: near) else {
            return nil
        }
        return RideWalkEstimate(
            rideID: ride.id,
            distanceMeters: near ? pathway : crow,
            walkingMinutes: WalkingEstimator.walkingMinutes(distanceMeters: pathway),
            label: label,
            isNearResort: near
        )
    }

    static func estimates(
        rides: [Ride],
        from origin: GeoCoordinate?,
        preferWalkingTime: Bool? = nil
    ) -> [String: RideWalkEstimate] {
        var output: [String: RideWalkEstimate] = [:]
        for ride in rides {
            if let estimate = estimate(ride: ride, from: origin, preferWalkingTime: preferWalkingTime) {
                output[ride.id] = estimate
            }
        }
        return output
    }
}
