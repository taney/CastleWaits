import Foundation

enum SnapshotLoader {
    static func refresh(client: APIClient = .shared, now: Date = Date()) async -> ParkSnapshot {
        async let destinationsTask = optional { try await client.fetchDestinations() }
        async let resortLiveTask = optional { try await client.fetchThemeParksLive(entityID: ThemeParksIDs.resortDestination) }
        async let dlLiveTask = optional { try await client.fetchThemeParksLive(entityID: ThemeParksIDs.disneylandPark) }
        async let dcaLiveTask = optional { try await client.fetchThemeParksLive(entityID: ThemeParksIDs.californiaAdventure) }
        async let dlChildrenTask = optional { try await client.fetchThemeParksChildren(entityID: ThemeParksIDs.disneylandPark) }
        async let dcaChildrenTask = optional { try await client.fetchThemeParksChildren(entityID: ThemeParksIDs.californiaAdventure) }
        async let dlScheduleTask = optional { try await client.fetchThemeParksSchedule(entityID: ThemeParksIDs.disneylandPark) }
        async let dcaScheduleTask = optional { try await client.fetchThemeParksSchedule(entityID: ThemeParksIDs.californiaAdventure) }
        async let qtDLTask = optional { try await client.fetchQueueTimes(parkID: 16) }
        async let qtDCATask = optional { try await client.fetchQueueTimes(parkID: 17) }

        let destinations = await destinationsTask
        _ = destinations.flatMap(ThemeParksMapper.resolveDisneyland(from:))

        let resortLive = await resortLiveTask
        let dlLive = await dlLiveTask
        let dcaLive = await dcaLiveTask
        let dlChildren = await dlChildrenTask
        let dcaChildren = await dcaChildrenTask
        let dlSchedule = await dlScheduleTask
        let dcaSchedule = await dcaScheduleTask
        let qtDL = await qtDLTask
        let qtDCA = await qtDCATask

        var themeParksRides: [Ride] = []
        if let resortLive {
            themeParksRides = ThemeParksMapper.rides(from: resortLive)
        }
        if themeParksRides.isEmpty {
            if let dlLive { themeParksRides.append(contentsOf: ThemeParksMapper.rides(from: dlLive)) }
            if let dcaLive { themeParksRides.append(contentsOf: ThemeParksMapper.rides(from: dcaLive)) }
        }

        var queueRecords: [QueueTimesRideRecord] = []
        if let qtDL { queueRecords.append(contentsOf: QueueTimesMapper.records(from: qtDL, park: .disneyland)) }
        if let qtDCA { queueRecords.append(contentsOf: QueueTimesMapper.records(from: qtDCA, park: .californiaAdventure)) }

        let themeParksAvailable = !themeParksRides.isEmpty
        let queueTimesAvailable = !queueRecords.isEmpty

        if !themeParksAvailable && !queueTimesAvailable {
            if var sample = SampleSnapshot.load() {
                sample.isOfflineSample = true
                sample.lastError = "Live sources unavailable. Showing the built-in preview snapshot."
                return sample
            }
            return ParkSnapshot(
                rides: [],
                hours: [],
                fetchedAt: now,
                sourceTimestamps: SourceTimestamps(themeParksWiki: nil, queueTimes: nil),
                themeParksAvailable: false,
                queueTimesAvailable: false,
                isOfflineSample: true,
                lastError: "Unable to load live wait times."
            )
        }

        let rides: [Ride]
        if themeParksAvailable && queueTimesAvailable {
            rides = DualSourceMerger.merge(themeParksRides: themeParksRides, queueTimesRecords: queueRecords)
        } else if themeParksAvailable {
            rides = themeParksRides
        } else {
            rides = DualSourceMerger.merge(themeParksRides: [], queueTimesRecords: queueRecords)
        }

        var liveCoordinates: [String: GeoCoordinate] = [:]
        if let dlChildren {
            liveCoordinates.merge(ThemeParksMapper.coordinates(from: dlChildren)) { _, new in new }
        }
        if let dcaChildren {
            liveCoordinates.merge(ThemeParksMapper.coordinates(from: dcaChildren)) { _, new in new }
        }
        let locatedRides = CoordinateResolver.attaching(rides, liveByEntityID: liveCoordinates)

        let day = ISO8601.todayInPark(now: now)
        var hours: [ParkHours] = []
        if let dlSchedule, let item = ThemeParksMapper.hours(from: dlSchedule, park: .disneyland, on: day) {
            hours.append(item)
        }
        if let dcaSchedule, let item = ThemeParksMapper.hours(from: dcaSchedule, park: .californiaAdventure, on: day) {
            hours.append(item)
        }

        let tpwStamp = rides.compactMap(\.themeParksLastUpdated).max()
        let qtStamp = rides.compactMap(\.queueTimesLastUpdated).max()

        var error: String?
        if !themeParksAvailable {
            error = "ThemeParks.wiki is unavailable. Showing Queue-Times.com data."
        } else if !queueTimesAvailable {
            error = "Queue-Times.com is unavailable. Showing ThemeParks.wiki data."
        }

        return ParkSnapshot(
            rides: locatedRides.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending },
            hours: hours,
            fetchedAt: now,
            sourceTimestamps: SourceTimestamps(themeParksWiki: tpwStamp, queueTimes: qtStamp),
            themeParksAvailable: themeParksAvailable,
            queueTimesAvailable: queueTimesAvailable,
            isOfflineSample: false,
            lastError: error
        )
    }

    private static func optional<T>(_ work: () async throws -> T) async -> T? {
        do { return try await work() } catch { return nil }
    }
}

enum SampleSnapshot {
    static func load(bundle: Bundle = .main) -> ParkSnapshot? {
        guard
            let resortURL = bundle.url(forResource: "themeparks-resort-live", withExtension: "json"),
            let qtDLURL = bundle.url(forResource: "queuetimes-dl", withExtension: "json"),
            let qtDCAURL = bundle.url(forResource: "queuetimes-dca", withExtension: "json"),
            let dlSchedURL = bundle.url(forResource: "themeparks-dl-schedule", withExtension: "json"),
            let dcaSchedURL = bundle.url(forResource: "themeparks-dca-schedule", withExtension: "json")
        else {
            return decodeFromDisk()
        }
        return decode(
            resortLive: try? Data(contentsOf: resortURL),
            qtDL: try? Data(contentsOf: qtDLURL),
            qtDCA: try? Data(contentsOf: qtDCAURL),
            dlSched: try? Data(contentsOf: dlSchedURL),
            dcaSched: try? Data(contentsOf: dcaSchedURL)
        )
    }

    static func decodeFromDisk(root: URL) -> ParkSnapshot? {
        decode(
            resortLive: try? Data(contentsOf: root.appendingPathComponent("themeparks-resort-live.json")),
            qtDL: try? Data(contentsOf: root.appendingPathComponent("queuetimes-dl.json")),
            qtDCA: try? Data(contentsOf: root.appendingPathComponent("queuetimes-dca.json")),
            dlSched: try? Data(contentsOf: root.appendingPathComponent("themeparks-dl-schedule.json")),
            dcaSched: try? Data(contentsOf: root.appendingPathComponent("themeparks-dca-schedule.json"))
        )
    }

    static func decodeFromDisk() -> ParkSnapshot? {
        let candidates = [
            URL(fileURLWithPath: "CastleWaits/Resources"),
            URL(fileURLWithPath: "CastleWaitsTests/Fixtures")
        ]
        for url in candidates {
            if let snapshot = decodeFromDisk(root: url) { return snapshot }
        }
        return nil
    }

    static func decode(
        resortLive: Data?,
        qtDL: Data?,
        qtDCA: Data?,
        dlSched: Data?,
        dcaSched: Data?
    ) -> ParkSnapshot? {
        let decoder = JSONDecoder()
        var themeParksRides: [Ride] = []
        if let resortLive, let live = try? decoder.decode(EntityLiveResponse.self, from: resortLive) {
            themeParksRides = ThemeParksMapper.rides(from: live)
        }
        var records: [QueueTimesRideRecord] = []
        if let qtDL, let response = try? decoder.decode(QueueTimesResponse.self, from: qtDL) {
            records.append(contentsOf: QueueTimesMapper.records(from: response, park: .disneyland))
        }
        if let qtDCA, let response = try? decoder.decode(QueueTimesResponse.self, from: qtDCA) {
            records.append(contentsOf: QueueTimesMapper.records(from: response, park: .californiaAdventure))
        }
        guard !themeParksRides.isEmpty || !records.isEmpty else { return nil }
        let rides = CoordinateResolver.attaching(
            DualSourceMerger.merge(themeParksRides: themeParksRides, queueTimesRecords: records)
        )
        var hours: [ParkHours] = []
        let day = ISO8601.todayInPark()
        if let dlSched, let schedule = try? decoder.decode(EntityScheduleResponse.self, from: dlSched),
           let item = ThemeParksMapper.hours(from: schedule, park: .disneyland, on: day) {
            hours.append(item)
        }
        if let dcaSched, let schedule = try? decoder.decode(EntityScheduleResponse.self, from: dcaSched),
           let item = ThemeParksMapper.hours(from: schedule, park: .californiaAdventure, on: day) {
            hours.append(item)
        }
        return ParkSnapshot(
            rides: rides,
            hours: hours,
            fetchedAt: Date(),
            sourceTimestamps: SourceTimestamps(
                themeParksWiki: rides.compactMap(\.themeParksLastUpdated).max(),
                queueTimes: rides.compactMap(\.queueTimesLastUpdated).max()
            ),
            themeParksAvailable: !themeParksRides.isEmpty,
            queueTimesAvailable: !records.isEmpty,
            isOfflineSample: true,
            lastError: "Preview snapshot"
        )
    }
}

enum FavoritesStore {
    static func load(from defaults: UserDefaults = .standard) -> Set<String> {
        Set(defaults.stringArray(forKey: SettingsKeys.favorites) ?? [])
    }

    static func save(_ favorites: Set<String>, to defaults: UserDefaults = .standard) {
        defaults.set(Array(favorites).sorted(), forKey: SettingsKeys.favorites)
    }
}
