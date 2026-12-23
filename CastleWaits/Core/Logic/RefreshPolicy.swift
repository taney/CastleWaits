import Foundation

enum RefreshTrigger: String, Sendable {
    case launch
    case foreground
    case manual
    case automatic
}

enum RefreshPolicy {
    /// Launch and foreground refreshes skip only when a fetch is already running
    /// or one finished within this window. 12 seconds sits in the requested 10–15s range
    /// so cold launch plus the first `.active` scene phase share a single fetch.
    static let activationDebounceInterval: TimeInterval = 12

    static func shouldRefresh(
        trigger: RefreshTrigger,
        isRefreshing: Bool,
        lastCompletedAt: Date?,
        now: Date = Date(),
        debounceInterval: TimeInterval = activationDebounceInterval
    ) -> Bool {
        if isRefreshing { return false }
        switch trigger {
        case .launch, .foreground:
            guard let lastCompletedAt else { return true }
            return now.timeIntervalSince(lastCompletedAt) >= debounceInterval
        case .manual, .automatic:
            return true
        }
    }
}

/// Serializes wait-time refreshes and keeps the previous snapshot visible until new data arrives.
actor WaitTimesRefreshController {
    private(set) var snapshot: ParkSnapshot
    private(set) var isRefreshing = false
    private(set) var lastCompletedAt: Date?
    private(set) var completedRefreshCount = 0

    private let debounceInterval: TimeInterval
    private let now: @Sendable () -> Date
    private let loader: @Sendable () async -> ParkSnapshot

    init(
        snapshot: ParkSnapshot,
        debounceInterval: TimeInterval = RefreshPolicy.activationDebounceInterval,
        now: @escaping @Sendable () -> Date = { Date() },
        loader: @escaping @Sendable () async -> ParkSnapshot
    ) {
        self.snapshot = snapshot
        self.debounceInterval = debounceInterval
        self.now = now
        self.loader = loader
    }

    /// Marks a refresh as started when policy allows it. Callers keep showing `snapshot`.
    func tryBegin(trigger: RefreshTrigger) -> Bool {
        let currentTime = now()
        guard RefreshPolicy.shouldRefresh(
            trigger: trigger,
            isRefreshing: isRefreshing,
            lastCompletedAt: lastCompletedAt,
            now: currentTime,
            debounceInterval: debounceInterval
        ) else {
            return false
        }
        isRefreshing = true
        return true
    }

    func loadSnapshot() async -> ParkSnapshot {
        await loader()
    }

    func finish(with next: ParkSnapshot) {
        snapshot = next
        lastCompletedAt = now()
        completedRefreshCount += 1
        isRefreshing = false
    }

    /// Returns `true` when a live fetch actually ran.
    @discardableResult
    func refresh(trigger: RefreshTrigger) async -> Bool {
        guard tryBegin(trigger: trigger) else { return false }
        let next = await loader()
        finish(with: next)
        return true
    }
}
