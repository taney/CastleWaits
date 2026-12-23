import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var snapshot: ParkSnapshot
    @Published var isRefreshing = false
    @Published var parkFilter: ParkFilter = .both
    @Published var statusFilter: StatusFilter = .all
    @Published var riderHeight: RiderHeightFilter = .all
    @Published var sort: RideSort = .waitAscending
    @Published var grouping: RideGrouping = .none
    @Published var searchText = ""
    @Published var favorites: Set<String>
    @Published var showSourcePopover = false

    @AppStorage(SettingsKeys.autoRefresh) var autoRefreshEnabled = true
    @AppStorage(SettingsKeys.showThumbnails) var showThumbnails = true

    private var autoRefreshTask: Task<Void, Never>?
    private let refresher: WaitTimesRefreshController
    private var didStart = false

    init(loader: (() async -> ParkSnapshot)? = nil) {
        favorites = FavoritesStore.load()
        let initial: ParkSnapshot
        if let sample = SampleSnapshot.load() {
            initial = sample
        } else {
            initial = ParkSnapshot(
                rides: [],
                hours: [],
                fetchedAt: Date(),
                sourceTimestamps: SourceTimestamps(themeParksWiki: nil, queueTimes: nil),
                themeParksAvailable: false,
                queueTimesAvailable: false,
                isOfflineSample: true,
                lastError: "Loading live wait times…"
            )
        }
        snapshot = initial
        refresher = WaitTimesRefreshController(snapshot: initial) {
            if let loader {
                return await loader()
            }
            return await SnapshotLoader.refresh()
        }
    }

    var sections: [RideSection] {
        RideQuery.apply(
            rides: snapshot.rides,
            parkFilter: parkFilter,
            statusFilter: statusFilter,
            riderHeight: riderHeight,
            search: searchText,
            sort: sort,
            grouping: grouping,
            favorites: favorites
        )
    }

    func start() {
        Task { await refresh(trigger: .launch) }
        guard !didStart else { return }
        didStart = true
        startAutoRefresh()
    }

    func handleSceneBecameActive() {
        Task { await refresh(trigger: .foreground) }
    }

    func startAutoRefresh() {
        autoRefreshTask?.cancel()
        autoRefreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5 * 60 * 1_000_000_000)
                guard let self, self.autoRefreshEnabled else { continue }
                await self.refresh(trigger: .automatic)
            }
        }
    }

    func refresh(force: Bool) async {
        await refresh(trigger: force ? .manual : .automatic)
    }

    func refresh(trigger: RefreshTrigger) async {
        guard await refresher.tryBegin(trigger: trigger) else { return }
        isRefreshing = true
        let next = await refresher.loadSnapshot()
        await refresher.finish(with: next)
        snapshot = next
        isRefreshing = false
    }

    func toggleFavorite(_ ride: Ride) {
        if favorites.contains(ride.id) {
            favorites.remove(ride.id)
        } else {
            favorites.insert(ride.id)
        }
        FavoritesStore.save(favorites)
    }

    func hours(for park: ParkID) -> ParkHours? {
        snapshot.hours.first(where: { $0.park == park })
    }
}
