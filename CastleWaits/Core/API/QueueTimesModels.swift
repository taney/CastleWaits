import Foundation

struct QueueTimesResponse: Codable, Sendable {
    var lands: [QueueTimesLandDTO]
    var rides: [QueueTimesRideDTO]
}

struct QueueTimesLandDTO: Codable, Sendable {
    var id: Int?
    var name: String
    var rides: [QueueTimesRideDTO]
}

struct QueueTimesRideDTO: Codable, Sendable {
    var id: Int
    var name: String
    var is_open: Bool
    var wait_time: Int
    var last_updated: String
}

struct QueueTimesRideRecord: Hashable, Sendable {
    var id: Int
    var name: String
    var park: ParkID
    var land: String
    var isOpen: Bool
    var waitMinutes: Int
    var lastUpdated: Date?
    var isSingleRiderListing: Bool
}

enum QueueTimesMapper {
    static func records(from response: QueueTimesResponse, park: ParkID) -> [QueueTimesRideRecord] {
        var output: [QueueTimesRideRecord] = []
        for land in response.lands {
            for ride in land.rides {
                output.append(record(from: ride, park: park, land: land.name))
            }
        }
        for ride in response.rides {
            output.append(record(from: ride, park: park, land: LandCatalog.land(for: ride.name, park: park)))
        }
        return output
    }

    static func ride(from record: QueueTimesRideRecord) -> Ride {
        let status: RideStatus = record.isOpen ? .operating : .closed
        let wait = record.isOpen ? record.waitMinutes : nil
        let image = ImageCatalog.record(for: record.name)
        return Ride(
            id: "qt-\(record.park.rawValue)-\(record.id)",
            name: record.name,
            park: record.park,
            land: LandCatalog.land(for: record.name, park: record.park, queueTimesLand: record.land),
            status: status,
            standbyWaitMinutes: wait,
            singleRiderWaitMinutes: nil,
            hasSingleRider: false,
            lightningLane: nil,
            height: HeightCatalog.requirement(for: record.name),
            lastUpdated: record.lastUpdated,
            themeParksLastUpdated: nil,
            queueTimesLastUpdated: record.lastUpdated,
            themeParksStatus: nil,
            queueTimesIsOpen: record.isOpen,
            themeParksWaitMinutes: nil,
            queueTimesWaitMinutes: wait,
            winningSource: .queueTimes,
            wikipediaTitle: image?.wikipediaTitle,
            fallbackImageURL: image?.fallbackURL,
            latitude: CoordinateCatalog.record(for: record.name, park: record.park)?.coordinate.latitude,
            longitude: CoordinateCatalog.record(for: record.name, park: record.park)?.coordinate.longitude
        )
    }

    private static func record(from ride: QueueTimesRideDTO, park: ParkID, land: String) -> QueueTimesRideRecord {
        QueueTimesRideRecord(
            id: ride.id,
            name: ride.name,
            park: park,
            land: land,
            isOpen: ride.is_open,
            waitMinutes: ride.wait_time,
            lastUpdated: ISO8601.parse(ride.last_updated),
            isSingleRiderListing: NameNormalizer.isSingleRiderListing(ride.name)
        )
    }
}
