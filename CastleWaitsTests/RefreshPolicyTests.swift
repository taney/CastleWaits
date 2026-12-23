import XCTest
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

final class RefreshPolicyTests: XCTestCase {
    func testLaunchRefreshRunsWhenNothingHasBeenFetchedYet() {
        XCTAssertTrue(
            RefreshPolicy.shouldRefresh(
                trigger: .launch,
                isRefreshing: false,
                lastCompletedAt: nil,
                now: Date(timeIntervalSince1970: 1_700_000_000)
            )
        )
    }

    func testForegroundResumeRefreshRunsAfterDebounceWindow() {
        let last = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertTrue(
            RefreshPolicy.shouldRefresh(
                trigger: .foreground,
                isRefreshing: false,
                lastCompletedAt: last,
                now: last.addingTimeInterval(16)
            )
        )
    }

    func testLaunchAndInitialActiveSceneShareDebounceWindow() {
        let last = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertFalse(
            RefreshPolicy.shouldRefresh(
                trigger: .foreground,
                isRefreshing: false,
                lastCompletedAt: last,
                now: last.addingTimeInterval(2)
            )
        )
        XCTAssertFalse(
            RefreshPolicy.shouldRefresh(
                trigger: .launch,
                isRefreshing: false,
                lastCompletedAt: last,
                now: last.addingTimeInterval(11)
            )
        )
        XCTAssertTrue(
            RefreshPolicy.shouldRefresh(
                trigger: .foreground,
                isRefreshing: false,
                lastCompletedAt: last,
                now: last.addingTimeInterval(12)
            )
        )
    }

    func testInFlightRefreshIsNeverDuplicated() {
        for trigger in [RefreshTrigger.launch, .foreground, .manual, .automatic] {
            XCTAssertFalse(
                RefreshPolicy.shouldRefresh(
                    trigger: trigger,
                    isRefreshing: true,
                    lastCompletedAt: nil
                ),
                "Expected \(trigger) to skip while a refresh is in flight"
            )
        }
    }

    func testManualRefreshIgnoresActivationDebounce() {
        let last = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertTrue(
            RefreshPolicy.shouldRefresh(
                trigger: .manual,
                isRefreshing: false,
                lastCompletedAt: last,
                now: last.addingTimeInterval(1)
            )
        )
    }

    func testLaunchRefreshFetchesAndKeepsExistingRidesVisible() async {
        let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_000))
        let loader = RecordingLoader(snapshot: makeSnapshot(wait: 25, fetchedAt: clock.now))
        let initial = makeSnapshot(wait: 40, fetchedAt: clock.now.addingTimeInterval(-600))
        let controller = WaitTimesRefreshController(
            snapshot: initial,
            now: { clock.now },
            loader: { await loader.load() }
        )

        let initialWait = await controller.snapshot.rides.first?.standbyWaitMinutes
        XCTAssertEqual(initialWait, 40)
        let ran = await controller.refresh(trigger: .launch)

        XCTAssertTrue(ran)
        XCTAssertEqual(loader.calls, 1)
        let refreshedWait = await controller.snapshot.rides.first?.standbyWaitMinutes
        let refreshing = await controller.isRefreshing
        let completed = await controller.completedRefreshCount
        XCTAssertEqual(refreshedWait, 25)
        XCTAssertFalse(refreshing)
        XCTAssertEqual(completed, 1)
    }

    func testForegroundResumeFetchesFreshDataAfterDebounce() async {
        let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_000))
        let loader = RecordingLoader(snapshot: makeSnapshot(wait: 10, fetchedAt: clock.now))
        let controller = WaitTimesRefreshController(
            snapshot: makeSnapshot(wait: 55, fetchedAt: clock.now),
            now: { clock.now },
            loader: { await loader.load() }
        )

        let launched = await controller.refresh(trigger: .launch)
        XCTAssertTrue(launched)
        loader.snapshot = makeSnapshot(wait: 15, fetchedAt: clock.now.addingTimeInterval(20))
        clock.now = clock.now.addingTimeInterval(20)

        let resumed = await controller.refresh(trigger: .foreground)
        XCTAssertTrue(resumed)
        XCTAssertEqual(loader.calls, 2)
        let resumedWait = await controller.snapshot.rides.first?.standbyWaitMinutes
        XCTAssertEqual(resumedWait, 15)
    }

    func testColdLaunchAndImmediateForegroundDoNotDoubleFetch() async {
        let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_000))
        let loader = RecordingLoader(snapshot: makeSnapshot(wait: 30, fetchedAt: clock.now))
        let controller = WaitTimesRefreshController(
            snapshot: makeSnapshot(wait: 45, fetchedAt: clock.now),
            now: { clock.now },
            loader: { await loader.load() }
        )

        let launched = await controller.refresh(trigger: .launch)
        let foreground = await controller.refresh(trigger: .foreground)

        XCTAssertTrue(launched)
        XCTAssertFalse(foreground)
        XCTAssertEqual(loader.calls, 1)
        let completed = await controller.completedRefreshCount
        XCTAssertEqual(completed, 1)
    }

    func testInFlightLaunchRefreshDeduplicatesForegroundResume() async {
        let clock = TestClock(now: Date(timeIntervalSince1970: 1_700_000_000))
        let loader = HoldingLoader(snapshot: makeSnapshot(wait: 20, fetchedAt: clock.now))
        let initial = makeSnapshot(wait: 50, fetchedAt: clock.now.addingTimeInterval(-120))
        let controller = WaitTimesRefreshController(
            snapshot: initial,
            now: { clock.now },
            loader: { await loader.load() }
        )

        async let launchResult = controller.refresh(trigger: .launch)
        await loader.waitUntilStarted()

        let refreshingDuringLaunch = await controller.isRefreshing
        let visibleWaitDuringLaunch = await controller.snapshot.rides.first?.standbyWaitMinutes
        XCTAssertTrue(refreshingDuringLaunch)
        XCTAssertEqual(visibleWaitDuringLaunch, 50)

        let foregroundResult = await controller.refresh(trigger: .foreground)
        XCTAssertFalse(foregroundResult)
        XCTAssertEqual(loader.calls, 1)

        loader.release()
        let launched = await launchResult
        XCTAssertTrue(launched)
        let finishedWait = await controller.snapshot.rides.first?.standbyWaitMinutes
        let refreshingAfterLaunch = await controller.isRefreshing
        XCTAssertEqual(finishedWait, 20)
        XCTAssertFalse(refreshingAfterLaunch)
        XCTAssertEqual(loader.calls, 1)
    }

    private func makeSnapshot(wait: Int, fetchedAt: Date) -> ParkSnapshot {
        ParkSnapshot(
            rides: [makeRide(name: "Space Mountain", wait: wait, updated: fetchedAt)],
            hours: [],
            fetchedAt: fetchedAt,
            sourceTimestamps: SourceTimestamps(themeParksWiki: fetchedAt, queueTimes: fetchedAt),
            themeParksAvailable: true,
            queueTimesAvailable: true,
            isOfflineSample: false,
            lastError: nil
        )
    }
}

private final class TestClock: @unchecked Sendable {
    var now: Date
    init(now: Date) { self.now = now }
}

private final class RecordingLoader: @unchecked Sendable {
    var snapshot: ParkSnapshot
    var calls = 0

    init(snapshot: ParkSnapshot) {
        self.snapshot = snapshot
    }

    func load() async -> ParkSnapshot {
        calls += 1
        return snapshot
    }
}

private final class HoldingLoader: @unchecked Sendable {
    var snapshot: ParkSnapshot
    var calls = 0
    private var started = false
    private var startWaiters: [CheckedContinuation<Void, Never>] = []
    private var releaseWaiters: [CheckedContinuation<Void, Never>] = []
    private var released = false

    init(snapshot: ParkSnapshot) {
        self.snapshot = snapshot
    }

    func load() async -> ParkSnapshot {
        calls += 1
        started = true
        let waiters = startWaiters
        startWaiters.removeAll()
        waiters.forEach { $0.resume() }

        if !released {
            await withCheckedContinuation { continuation in
                releaseWaiters.append(continuation)
            }
        }
        return snapshot
    }

    func waitUntilStarted() async {
        if started { return }
        await withCheckedContinuation { continuation in
            startWaiters.append(continuation)
        }
    }

    func release() {
        released = true
        let waiters = releaseWaiters
        releaseWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }
}
