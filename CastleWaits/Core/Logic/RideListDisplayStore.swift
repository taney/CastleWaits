import Foundation

struct RideDisplayFingerprint: Hashable, Sendable {
    var id: String
    var name: String
    var park: ParkID
    var land: String
    var status: RideStatus
    var waitMinutes: Int?
    var heightBadge: String
    var walkLabel: String?
    var isFavorite: Bool
    var hasSingleRider: Bool
    var lightningAvailable: Bool
    var showThumbnail: Bool
}

struct RideListDisplaySnapshot: Equatable, Sendable {
    var sections: [RideSection]
    var fingerprints: [RideDisplayFingerprint]
    var generation: Int

    static let empty = RideListDisplaySnapshot(sections: [], fingerprints: [], generation: 0)
}

enum RideListDisplayStore {
    static func fingerprints(
        sections: [RideSection],
        walkLabels: [String: String],
        showThumbnails: Bool
    ) -> [RideDisplayFingerprint] {
        sections.flatMap(\.rides).map { ride in
            RideDisplayFingerprint(
                id: ride.id,
                name: ride.name,
                park: ride.park,
                land: ride.land,
                status: ride.status,
                waitMinutes: ride.standbyWaitMinutes,
                heightBadge: ride.height.badge,
                walkLabel: walkLabels[ride.id],
                isFavorite: ride.isFavorite,
                hasSingleRider: ride.hasSingleRider,
                lightningAvailable: ride.lightningLane?.isAvailable == true,
                showThumbnail: showThumbnails
            )
        }
    }

    /// Absorb incoming wait/location updates and publish only when visible fields change.
    /// While the list is scrolling, keep the last published snapshot.
    static func reduce(
        current: RideListDisplaySnapshot,
        nextSections: [RideSection],
        walkLabels: [String: String],
        showThumbnails: Bool,
        isScrolling: Bool
    ) -> (snapshot: RideListDisplaySnapshot, didPublish: Bool, heldForScroll: Bool) {
        let nextPrints = fingerprints(
            sections: nextSections,
            walkLabels: walkLabels,
            showThumbnails: showThumbnails
        )
        if isScrolling {
            return (current, false, nextPrints != current.fingerprints)
        }
        if nextPrints == current.fingerprints, current.sections.map(\.id) == nextSections.map(\.id) {
            return (current, false, false)
        }
        let published = RideListDisplaySnapshot(
            sections: nextSections,
            fingerprints: nextPrints,
            generation: current.generation + 1
        )
        return (published, true, false)
    }
}

enum CoordinateResolver {
    static func attaching(
        _ rides: [Ride],
        liveByEntityID: [String: GeoCoordinate] = [:]
    ) -> [Ride] {
        rides.map { ride in
            var copy = ride
            if let live = liveByEntityID[ride.id], live.isValid {
                copy.latitude = live.latitude
                copy.longitude = live.longitude
                return copy
            }
            if let latitude = copy.latitude, let longitude = copy.longitude,
               GeoCoordinate.isValid(latitude: latitude, longitude: longitude) {
                return copy
            }
            if let coordinate = CoordinateCatalog.coordinate(for: copy) {
                copy.latitude = coordinate.latitude
                copy.longitude = coordinate.longitude
            }
            return copy
        }
    }
}
