import Foundation

enum DualSourceMerger {
    static func merge(
        themeParksRides: [Ride],
        queueTimesRecords: [QueueTimesRideRecord]
    ) -> [Ride] {
        var qtByKey: [String: QueueTimesRideRecord] = [:]
        var qtSingleRider: [String: QueueTimesRideRecord] = [:]

        for record in queueTimesRecords {
            if record.isSingleRiderListing {
                let key = "\(record.park.rawValue)|\(NameNormalizer.strippingSingleRider(record.name))"
                qtSingleRider[key] = record
            } else {
                let key = "\(record.park.rawValue)|\(NameNormalizer.normalize(record.name))"
                qtByKey[key] = record
            }
        }

        var usedQT = Set<String>()
        var merged: [Ride] = []

        for ride in themeParksRides {
            let key = ride.matchKey
            if let qt = qtByKey[key] ?? fuzzyMatch(ride: ride, in: qtByKey) {
                usedQT.insert("\(qt.park.rawValue)|\(NameNormalizer.normalize(qt.name))")
                merged.append(merge(themeParks: ride, queueTimes: qt, singleRider: qtSingleRider[key] ?? qtSingleRider[ride.matchKey]))
            } else {
                var copy = ride
                if copy.land.isEmpty || copy.land == copy.park.displayName {
                    copy.land = LandCatalog.land(for: copy.name, park: copy.park)
                }
                merged.append(copy)
            }
        }

        for (key, record) in qtByKey where !usedQT.contains(key) {
            var ride = QueueTimesMapper.ride(from: record)
            if let single = qtSingleRider[key] {
                ride.hasSingleRider = true
                ride.singleRiderWaitMinutes = single.isOpen ? single.waitMinutes : nil
            }
            merged.append(ride)
        }

        return merged
    }

    static func merge(
        themeParks: Ride,
        queueTimes: QueueTimesRideRecord,
        singleRider: QueueTimesRideRecord? = nil
    ) -> Ride {
        var result = themeParks
        result.queueTimesLastUpdated = queueTimes.lastUpdated
        result.queueTimesIsOpen = queueTimes.isOpen
        result.queueTimesWaitMinutes = queueTimes.isOpen ? queueTimes.waitMinutes : nil
        result.land = LandCatalog.land(for: themeParks.name, park: themeParks.park, queueTimesLand: queueTimes.land)

        if result.hasSingleRider == false, let singleRider {
            result.hasSingleRider = true
            if result.singleRiderWaitMinutes == nil, singleRider.isOpen {
                result.singleRiderWaitMinutes = singleRider.waitMinutes
            }
        }

        let tpwDate = themeParks.themeParksLastUpdated ?? themeParks.lastUpdated
        let qtDate = queueTimes.lastUpdated
        let queueTimesIsFresher: Bool = {
            switch (tpwDate, qtDate) {
            case let (tpw?, qt?): return qt > tpw
            case (nil, .some): return true
            case (.some, nil): return false
            case (nil, nil): return false
            }
        }()

        if themeParks.status == .refurbishment {
            // ThemeParks.wiki is the only source that reports refurbishment.
            result.status = .refurbishment
            result.standbyWaitMinutes = nil
            result.winningSource = .themeParksWiki
            result.lastUpdated = tpwDate ?? qtDate
            return result
        }

        if queueTimesIsFresher {
            result.winningSource = .queueTimes
            result.lastUpdated = qtDate
            if queueTimes.isOpen {
                result.status = .operating
                result.standbyWaitMinutes = queueTimes.waitMinutes
            } else if themeParks.status == .down {
                result.status = .down
                result.standbyWaitMinutes = nil
            } else {
                result.status = .closed
                result.standbyWaitMinutes = nil
            }
        } else {
            result.winningSource = .themeParksWiki
            result.lastUpdated = tpwDate ?? qtDate
            result.status = themeParks.status
            result.standbyWaitMinutes = themeParks.status == .operating ? themeParks.standbyWaitMinutes : themeParks.standbyWaitMinutes
        }

        // Preserve richer ThemeParks.wiki metadata regardless of which wait/status won.
        result.hasSingleRider = themeParks.hasSingleRider || result.hasSingleRider
        result.singleRiderWaitMinutes = themeParks.singleRiderWaitMinutes ?? result.singleRiderWaitMinutes
        result.lightningLane = themeParks.lightningLane
        result.themeParksStatus = themeParks.status
        result.themeParksWaitMinutes = themeParks.standbyWaitMinutes
        result.themeParksLastUpdated = tpwDate
        result.latitude = themeParks.latitude ?? result.latitude
        result.longitude = themeParks.longitude ?? result.longitude
        return result
    }

    private static func fuzzyMatch(ride: Ride, in table: [String: QueueTimesRideRecord]) -> QueueTimesRideRecord? {
        let needle = NameNormalizer.normalize(ride.name)
        let prefix = "\(ride.park.rawValue)|"
        var best: QueueTimesRideRecord?
        var bestScore = 0
        for (key, record) in table where key.hasPrefix(prefix) {
            let hay = NameNormalizer.normalize(record.name)
            if hay == needle { return record }
            if hay.contains(needle) || needle.contains(hay) {
                let score = min(hay.count, needle.count)
                if score > bestScore {
                    bestScore = score
                    best = record
                }
            }
        }
        return bestScore >= 8 ? best : nil
    }
}
