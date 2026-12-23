import Foundation

struct DestinationsResponse: Codable, Sendable {
    var destinations: [DestinationDTO]
}

struct DestinationDTO: Codable, Sendable {
    var id: String
    var name: String
    var slug: String?
    var parks: [DestinationParkDTO]
}

struct DestinationParkDTO: Codable, Sendable {
    var id: String
    var name: String
}

struct EntityLiveResponse: Codable, Sendable {
    var id: String
    var name: String
    var entityType: String
    var timezone: String?
    var liveData: [LiveEntityDTO]
}

struct LiveEntityDTO: Codable, Sendable {
    var id: String
    var name: String
    var entityType: String
    var parkId: String?
    var status: String?
    var lastUpdated: String?
    var queue: LiveQueueDTO?
    var location: ThemeParksLocationDTO?
}

struct EntityChildrenResponse: Codable, Sendable {
    var id: String
    var name: String
    var entityType: String
    var children: [ChildEntityDTO]
}

struct ChildEntityDTO: Codable, Sendable {
    var id: String
    var name: String
    var entityType: String
    var parkId: String?
    var location: ThemeParksLocationDTO?
}

struct LiveQueueDTO: Codable, Sendable {
    var STANDBY: StandbyQueueDTO?
    var SINGLE_RIDER: StandbyQueueDTO?
    var RETURN_TIME: ReturnTimeQueueDTO?
    var PAID_RETURN_TIME: PaidReturnTimeQueueDTO?
}

struct StandbyQueueDTO: Codable, Sendable {
    var waitTime: Int?
}

struct ReturnTimeQueueDTO: Codable, Sendable {
    var state: String?
    var returnStart: String?
    var returnEnd: String?
}

struct PaidReturnTimeQueueDTO: Codable, Sendable {
    var state: String?
    var returnStart: String?
    var returnEnd: String?
    var price: PriceDTO?
}

struct PriceDTO: Codable, Sendable {
    var amount: Int?
    var currency: String?
    var formatted: String?
}

struct EntityScheduleResponse: Codable, Sendable {
    var id: String
    var name: String
    var entityType: String
    var timezone: String?
    var schedule: [ParkScheduleDayDTO]
}

struct ParkScheduleDayDTO: Codable, Sendable {
    var date: String
    var type: String?
    var openingTime: String?
    var closingTime: String?
}

enum ThemeParksMapper {
    static func rides(from response: EntityLiveResponse) -> [Ride] {
        response.liveData.compactMap { entity in
            guard entity.entityType.uppercased() == "ATTRACTION" else { return nil }
            guard let park = ParkID.fromThemeParksParkID(entity.parkId) ?? inferPark(from: response) else {
                return nil
            }
            return ride(from: entity, park: park)
        }
    }

    static func ride(from entity: LiveEntityDTO, park: ParkID) -> Ride {
        let status = RideStatus(rawValue: (entity.status ?? "UNKNOWN").uppercased()) ?? .unknown
        let queue = entity.queue
        let standby = queue?.STANDBY?.waitTime
        let single = queue?.SINGLE_RIDER
        let lightning = lightningLane(from: queue)
        let updated = ISO8601.parse(entity.lastUpdated)
        let image = ImageCatalog.record(for: entity.name)
        let liveCoordinate = entity.location?.coordinate
            ?? CoordinateCatalog.record(themeParksEntityID: entity.id)?.coordinate
            ?? CoordinateCatalog.record(for: entity.name, park: park)?.coordinate
        return Ride(
            id: entity.id,
            name: entity.name,
            park: park,
            land: LandCatalog.land(for: entity.name, park: park),
            status: status,
            standbyWaitMinutes: status == .operating ? standby : standby,
            singleRiderWaitMinutes: single?.waitTime,
            hasSingleRider: single != nil,
            lightningLane: lightning,
            height: HeightCatalog.requirement(for: entity.name),
            lastUpdated: updated,
            themeParksLastUpdated: updated,
            queueTimesLastUpdated: nil,
            themeParksStatus: status,
            queueTimesIsOpen: nil,
            themeParksWaitMinutes: standby,
            queueTimesWaitMinutes: nil,
            winningSource: .themeParksWiki,
            wikipediaTitle: image?.wikipediaTitle,
            fallbackImageURL: image?.fallbackURL,
            latitude: liveCoordinate?.latitude,
            longitude: liveCoordinate?.longitude
        )
    }

    static func coordinates(from children: EntityChildrenResponse) -> [String: GeoCoordinate] {
        var output: [String: GeoCoordinate] = [:]
        for child in children.children {
            guard child.entityType.uppercased() == "ATTRACTION" || child.entityType.uppercased() == "SHOW" else {
                continue
            }
            if let coordinate = child.location?.coordinate {
                output[child.id] = coordinate
            }
        }
        return output
    }

    static func hours(from response: EntityScheduleResponse, park: ParkID, on day: String) -> ParkHours? {
        let match = response.schedule.first(where: { $0.date == day })
            ?? response.schedule.first
        guard let match else { return nil }
        return ParkHours(
            park: park,
            date: match.date,
            openingTime: ISO8601.parse(match.openingTime),
            closingTime: ISO8601.parse(match.closingTime),
            scheduleType: match.type
        )
    }

    static func resolveDisneyland(from destinations: DestinationsResponse) -> (destinationID: String, parks: [ParkID: String])? {
        guard let resort = destinations.destinations.first(where: {
            $0.name.localizedCaseInsensitiveContains("Disneyland Resort") && !$0.name.localizedCaseInsensitiveContains("Paris")
        }) else { return nil }
        var parks: [ParkID: String] = [:]
        for park in resort.parks {
            if park.name.localizedCaseInsensitiveContains("California Adventure") {
                parks[.californiaAdventure] = park.id
            } else if park.name.localizedCaseInsensitiveContains("Disneyland Park") {
                parks[.disneyland] = park.id
            }
        }
        return (resort.id, parks)
    }

    private static func inferPark(from response: EntityLiveResponse) -> ParkID? {
        ParkID.fromThemeParksParkID(response.id)
    }

    private static func lightningLane(from queue: LiveQueueDTO?) -> LightningLaneInfo? {
        if let paid = queue?.PAID_RETURN_TIME {
            return LightningLaneInfo(
                kind: .individual,
                state: paid.state,
                returnStart: ISO8601.parse(paid.returnStart),
                returnEnd: ISO8601.parse(paid.returnEnd),
                priceFormatted: paid.price?.formatted
            )
        }
        if let ret = queue?.RETURN_TIME {
            return LightningLaneInfo(
                kind: .multiPass,
                state: ret.state,
                returnStart: ISO8601.parse(ret.returnStart),
                returnEnd: ISO8601.parse(ret.returnEnd),
                priceFormatted: nil
            )
        }
        return nil
    }
}
