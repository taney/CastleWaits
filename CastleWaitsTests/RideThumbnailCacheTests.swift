import XCTest
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

final class RideThumbnailCacheTests: XCTestCase {
    private var directory: URL!

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("RideThumbnailCacheTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let directory {
            try? FileManager.default.removeItem(at: directory)
        }
    }

    func testSHA256MatchesKnownDigest() {
        XCTAssertEqual(
            RideThumbnailHash.sha256Hex("abc"),
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        )
        XCTAssertEqual(RideThumbnailHash.sha256Hex("DL|space mountain").count, 64)
    }

    func testMemoryAndDiskRoundTripAvoidsASecondNetworkFetch() async throws {
        let networking = MockRideThumbnailNetworking()
        networking.summaries["Space_Mountain_(Disneyland)"] = WikipediaSummary(
            title: "Space Mountain",
            thumbnail: WikipediaImage(source: "https://example.test/space.jpg", width: 320, height: 240),
            originalimage: nil
        )
        networking.images["https://example.test/space.jpg"] = Data("space-bytes".utf8)

        let ride = makeRide(name: "Space Mountain")
        let memory = RideThumbnailMemoryStore()
        let cache = makeCache(networking: networking, memory: memory)

        let first = await cache.imageData(for: ride)
        XCTAssertEqual(first, Data("space-bytes".utf8))
        XCTAssertEqual(networking.summaryCalls, 1)
        XCTAssertEqual(networking.imageCalls, 1)
        XCTAssertEqual(cacheMemoryHit(memory, ride: ride), Data("space-bytes".utf8))

        let second = await cache.imageData(for: ride)
        XCTAssertEqual(second, first)
        XCTAssertEqual(networking.summaryCalls, 1)
        XCTAssertEqual(networking.imageCalls, 1)

        let relaunchedMemory = RideThumbnailMemoryStore()
        let relaunched = makeCache(networking: networking, memory: relaunchedMemory)
        XCTAssertNil(relaunchedMemory.data(for: ride.matchKey))
        let fromDisk = await relaunched.imageData(for: ride)
        XCTAssertEqual(fromDisk, first)
        XCTAssertEqual(networking.summaryCalls, 1)
        XCTAssertEqual(networking.imageCalls, 1)
        XCTAssertEqual(relaunchedMemory.data(for: ride.matchKey), first)
    }

    func testURLMapPersistsAcrossCacheInstances() async throws {
        let networking = MockRideThumbnailNetworking()
        networking.summaries["Space_Mountain_(Disneyland)"] = WikipediaSummary(
            title: "Space Mountain",
            thumbnail: WikipediaImage(source: "https://example.test/space.jpg", width: 200, height: 200),
            originalimage: nil
        )
        networking.images["https://example.test/space.jpg"] = Data("mapped".utf8)

        let ride = makeRide(name: "Space Mountain")
        let cache = makeCache(networking: networking, memory: RideThumbnailMemoryStore())
        _ = await cache.imageData(for: ride)

        let persisted = await cache.persistedURLMap()
        XCTAssertEqual(persisted.entries[ride.matchKey]?.url, "https://example.test/space.jpg")
        XCTAssertEqual(persisted.entries[ride.matchKey]?.missing, false)

        let mapURL = directory.appendingPathComponent(RideThumbnailCacheConfig.urlMapFileName)
        XCTAssertTrue(FileManager.default.fileExists(atPath: mapURL.path))

        try FileManager.default.removeItem(at: directory.appendingPathComponent("\(RideThumbnailHash.sha256Hex(ride.matchKey)).img"))
        let relaunched = makeCache(networking: networking, memory: RideThumbnailMemoryStore())
        let restored = await relaunched.persistedURLMap()
        XCTAssertEqual(restored.entries[ride.matchKey]?.url, "https://example.test/space.jpg")

        _ = await relaunched.imageData(for: ride)
        XCTAssertEqual(networking.summaryCalls, 1, "A persisted URL map should skip Wikipedia on relaunch")
        XCTAssertEqual(networking.imageCalls, 2)
    }

    func testNegativeCacheAvoidsWikipediaUntilTTLExpires() async throws {
        let networking = MockRideThumbnailNetworking()
        networking.summaries["Unknown_Ride"] = WikipediaSummary(title: "Unknown Ride", thumbnail: nil, originalimage: nil)

        var ride = makeRide(name: "Mystery Coaster")
        ride.wikipediaTitle = "Unknown_Ride"
        ride.fallbackImageURL = nil

        let clock = TestClock(now: Date(timeIntervalSince1970: 1_800_000_000))
        let cache = makeCache(networking: networking, memory: RideThumbnailMemoryStore(), now: { clock.now })
        let missing = await cache.imageData(for: ride)
        XCTAssertNil(missing)
        XCTAssertEqual(networking.summaryCalls, 1)

        let relaunched = makeCache(networking: networking, memory: RideThumbnailMemoryStore(), now: { clock.now })
        let stillMissing = await relaunched.imageData(for: ride)
        XCTAssertNil(stillMissing)
        XCTAssertEqual(networking.summaryCalls, 1)

        clock.now = clock.now.addingTimeInterval(RideThumbnailCacheConfig.negativeTTL + 1)
        let expired = makeCache(networking: networking, memory: RideThumbnailMemoryStore(), now: { clock.now })
        _ = await expired.imageData(for: ride)
        XCTAssertEqual(networking.summaryCalls, 2)
    }

    func testConcurrentRequestsDeduplicatePerRideKey() async throws {
        let networking = MockRideThumbnailNetworking()
        networking.delayNanoseconds = 80_000_000
        networking.summaries["Space_Mountain_(Disneyland)"] = WikipediaSummary(
            title: "Space Mountain",
            thumbnail: WikipediaImage(source: "https://example.test/space.jpg", width: 120, height: 120),
            originalimage: nil
        )
        networking.images["https://example.test/space.jpg"] = Data("dedup".utf8)

        let ride = makeRide(name: "Space Mountain")
        let cache = makeCache(networking: networking, memory: RideThumbnailMemoryStore())

        async let first = cache.imageData(for: ride)
        async let second = cache.imageData(for: ride)
        async let third = cache.imageData(for: ride)
        let results = await (first, second, third)

        XCTAssertEqual(results.0, Data("dedup".utf8))
        XCTAssertEqual(results.1, results.0)
        XCTAssertEqual(results.2, results.0)
        XCTAssertEqual(networking.summaryCalls, 1)
        XCTAssertEqual(networking.imageCalls, 1)
    }

    func testConcurrentFetchesStayWithinTheRequestCap() async throws {
        let networking = MockRideThumbnailNetworking()
        networking.delayNanoseconds = 40_000_000
        var rides: [Ride] = []
        for index in 0..<8 {
            let title = "Ride_\(index)"
            let url = "https://example.test/ride-\(index).jpg"
            networking.summaries[title] = WikipediaSummary(
                title: title,
                thumbnail: WikipediaImage(source: url, width: 80, height: 80),
                originalimage: nil
            )
            networking.images[url] = Data("img-\(index)".utf8)
            var ride = makeRide(id: "ride-\(index)", name: "Ride \(index)")
            ride.wikipediaTitle = title
            ride.fallbackImageURL = URL(string: url)
            rides.append(ride)
        }

        let gate = RideThumbnailRequestGate(maxConcurrent: 3)
        let gated = GatedMockNetworking(inner: networking, gate: gate)
        let cache = makeCache(networking: gated, memory: RideThumbnailMemoryStore())

        await withTaskGroup(of: Data?.self) { group in
            for ride in rides {
                group.addTask { await cache.imageData(for: ride) }
            }
            for await _ in group {}
        }

        XCTAssertLessThanOrEqual(networking.maxConcurrent, 3)
        XCTAssertEqual(networking.imageCalls, 8)
    }

    func testClearRemovesDiskMemoryAndURLMap() async throws {
        let networking = MockRideThumbnailNetworking()
        networking.summaries["Space_Mountain_(Disneyland)"] = WikipediaSummary(
            title: "Space Mountain",
            thumbnail: WikipediaImage(source: "https://example.test/space.jpg", width: 100, height: 100),
            originalimage: nil
        )
        networking.images["https://example.test/space.jpg"] = Data("clear-me".utf8)

        let ride = makeRide(name: "Space Mountain")
        let memory = RideThumbnailMemoryStore()
        let cache = makeCache(networking: networking, memory: memory)
        _ = await cache.imageData(for: ride)

        let before = await cache.stats()
        XCTAssertEqual(before.imageCount, 1)
        XCTAssertGreaterThan(before.totalBytes, 0)
        XCTAssertTrue(before.summary.contains("1 image"))

        await cache.clear()
        let after = await cache.stats()
        XCTAssertEqual(after, .empty)
        XCTAssertNil(memory.data(for: ride.matchKey))
        let clearedMap = await cache.persistedURLMap()
        XCTAssertTrue(clearedMap.entries.isEmpty)

        _ = await cache.imageData(for: ride)
        XCTAssertEqual(networking.summaryCalls, 2)
        XCTAssertEqual(networking.imageCalls, 2)
    }

    func testExpiredImageIsRefetchedAndStaleBytesSurviveNetworkFailure() async throws {
        let networking = MockRideThumbnailNetworking()
        networking.summaries["Space_Mountain_(Disneyland)"] = WikipediaSummary(
            title: "Space Mountain",
            thumbnail: WikipediaImage(source: "https://example.test/space.jpg", width: 100, height: 100),
            originalimage: nil
        )
        networking.images["https://example.test/space.jpg"] = Data("fresh".utf8)

        let ride = makeRide(name: "Space Mountain")
        let clock = TestClock(now: Date(timeIntervalSince1970: 1_800_000_000))
        let cache = makeCache(networking: networking, memory: RideThumbnailMemoryStore(), now: { clock.now })
        let original = await cache.imageData(for: ride)
        XCTAssertEqual(original, Data("fresh".utf8))

        clock.now = clock.now.addingTimeInterval(RideThumbnailCacheConfig.imageTTL + 5)
        networking.images["https://example.test/space.jpg"] = Data("newer".utf8)
        let refreshedCache = makeCache(networking: networking, memory: RideThumbnailMemoryStore(), now: { clock.now })
        let refreshed = await refreshedCache.imageData(for: ride)
        XCTAssertEqual(refreshed, Data("newer".utf8))
        XCTAssertEqual(networking.imageCalls, 2)

        clock.now = clock.now.addingTimeInterval(RideThumbnailCacheConfig.imageTTL + 5)
        networking.failImages = true
        let offline = makeCache(networking: networking, memory: RideThumbnailMemoryStore(), now: { clock.now })
        let stale = await offline.imageData(for: ride)
        XCTAssertEqual(stale, Data("newer".utf8))
    }

    func testCacheStatsSummaryFormatsCountAndSize() {
        XCTAssertEqual(RideThumbnailCacheStats(imageCount: 42, totalBytes: 1_887_437).summary, "42 images · 1.8 MB")
        XCTAssertEqual(RideThumbnailCacheStats.empty.summary, "0 images · 0 B")
    }

    private func makeCache(
        networking: any RideThumbnailNetworking,
        memory: RideThumbnailMemoryStore,
        now: @escaping @Sendable () -> Date = { Date() }
    ) -> RideThumbnailCache {
        RideThumbnailCache(
            directory: directory,
            networking: networking,
            processor: PassthroughThumbnailProcessor(),
            memory: memory,
            now: now
        )
    }

    private func cacheMemoryHit(_ memory: RideThumbnailMemoryStore, ride: Ride) -> Data? {
        memory.data(for: ride.matchKey)
    }
}

private final class TestClock: @unchecked Sendable {
    var now: Date
    init(now: Date) { self.now = now }
}

private final class MockRideThumbnailNetworking: RideThumbnailNetworking, @unchecked Sendable {
    var summaries: [String: WikipediaSummary] = [:]
    var images: [String: Data] = [:]
    var summaryCalls = 0
    var imageCalls = 0
    var delayNanoseconds: UInt64 = 0
    var failImages = false
    var currentConcurrent = 0
    var maxConcurrent = 0
    private let lock = NSLock()

    func wikipediaSummary(title: String) async throws -> WikipediaSummary {
        try await track()
        return try withLock {
            summaryCalls += 1
            if let summary = summaries[title] { return summary }
            throw APIClientError.httpStatus(404)
        }
    }

    func imageData(from url: URL) async throws -> Data {
        try await track()
        return try withLock {
            imageCalls += 1
            if failImages { throw APIClientError.httpStatus(503) }
            if let data = images[url.absoluteString] { return data }
            throw APIClientError.emptyBody
        }
    }

    private func track() async throws {
        withLock {
            currentConcurrent += 1
            maxConcurrent = max(maxConcurrent, currentConcurrent)
        }
        defer {
            withLock {
                currentConcurrent -= 1
            }
        }
        let delay = withLock { delayNanoseconds }
        if delay > 0 {
            try await Task.sleep(nanoseconds: delay)
        }
    }

    private func withLock<T>(_ work: () throws -> T) rethrows -> T {
        lock.lock()
        defer { lock.unlock() }
        return try work()
    }
}

private struct GatedMockNetworking: RideThumbnailNetworking {
    var inner: MockRideThumbnailNetworking
    var gate: RideThumbnailRequestGate

    func wikipediaSummary(title: String) async throws -> WikipediaSummary {
        try await gate.withPermit {
            try await inner.wikipediaSummary(title: title)
        }
    }

    func imageData(from url: URL) async throws -> Data {
        try await gate.withPermit {
            try await inner.imageData(from: url)
        }
    }
}
