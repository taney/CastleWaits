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
    @Published var selectedRideID: String?
    @Published var favorites: Set<String>
    @Published var showSourcePopover = false

    @AppStorage(SettingsKeys.autoRefresh) var autoRefreshEnabled = true
    @AppStorage(SettingsKeys.showThumbnails) var showThumbnails = true

    private var refreshTask: Task<Void, Never>?
    private var autoRefreshTask: Task<Void, Never>?
    private let minimumManualInterval: TimeInterval = 20
    private var lastManualRefresh: Date?

    init() {
        favorites = FavoritesStore.load()
        if let sample = SampleSnapshot.load() {
            snapshot = sample
        } else {
            snapshot = ParkSnapshot(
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

    var selectedRide: Ride? {
        snapshot.rides.first(where: { $0.id == selectedRideID })
    }

    func start() {
        Task { await refresh(force: true) }
        startAutoRefresh()
    }

    func startAutoRefresh() {
        autoRefreshTask?.cancel()
        autoRefreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5 * 60 * 1_000_000_000)
                guard let self, self.autoRefreshEnabled else { continue }
                await self.refresh(force: false)
            }
        }
    }

    func refresh(force: Bool) async {
        if isRefreshing { return }
        if !force, let lastManualRefresh, Date().timeIntervalSince(lastManualRefresh) < minimumManualInterval {
            return
        }
        isRefreshing = true
        lastManualRefresh = Date()
        let next = await SnapshotLoader.refresh()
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
