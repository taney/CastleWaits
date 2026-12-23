import Foundation
import SwiftUI

enum AppTab: String, Hashable, CaseIterable, Identifiable {
    case waits
    case map

    var id: String { rawValue }

    var title: String {
        switch self {
        case .waits: return "Waits"
        case .map: return "Map"
        }
    }
}

enum ParkMapStyle: String, CaseIterable, Identifiable, Hashable {
    case standard
    case hybrid
    case imagery

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: return "Standard"
        case .hybrid: return "Hybrid"
        case .imagery: return "Imagery"
        }
    }
}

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
    @Published var selectedTab: AppTab = .waits
    @Published var mapParkFilter: ParkFilter = .both
    @Published var mapStyle: ParkMapStyle = .standard
    @Published var mapSelectedRideID: String?
    @Published var navigation = NavigationSession.idle
    @Published var displayedList = RideListDisplaySnapshot.empty
    @Published var isRideListScrolling = false

    @AppStorage(SettingsKeys.autoRefresh) var autoRefreshEnabled = true
    @AppStorage(SettingsKeys.showThumbnails) var showThumbnails = true

    private var autoRefreshTask: Task<Void, Never>?
    private let refresher: WaitTimesRefreshController
    private var didStart = false
    private var pendingDisplayRefresh = false
    private var latestWalkLabels: [String: String] = [:]
    private var latestWalkMinutes: [String: Int] = [:]
    private var latestOrigin: GeoCoordinate?
    private var latestPreferWalking = false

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
        rebuildDisplayedList(force: true)
    }

    var sections: [RideSection] {
        displayedList.sections
    }

    var queriedSections: [RideSection] {
        RideQuery.apply(
            rides: snapshot.rides,
            parkFilter: parkFilter,
            statusFilter: statusFilter,
            riderHeight: riderHeight,
            search: searchText,
            sort: sort,
            grouping: grouping,
            favorites: favorites,
            walkMinutesByRideID: latestWalkMinutes
        )
    }

    var mapRides: [Ride] {
        snapshot.rides.filter { ride in
            mapParkFilter.matches(ride.park) && CoordinateCatalog.coordinate(for: ride) != nil
        }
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
        rebuildDisplayedList()
    }

    func toggleFavorite(_ ride: Ride) {
        if favorites.contains(ride.id) {
            favorites.remove(ride.id)
        } else {
            favorites.insert(ride.id)
        }
        FavoritesStore.save(favorites)
        rebuildDisplayedList()
    }

    func hours(for park: ParkID) -> ParkHours? {
        snapshot.hours.first(where: { $0.park == park })
    }

    func walkEstimate(for ride: Ride) -> RideWalkEstimate? {
        RideWalkEstimator.estimate(
            ride: ride,
            from: latestOrigin,
            preferWalkingTime: latestPreferWalking
        )
    }

    func walkLabel(for ride: Ride) -> String? {
        if let label = latestWalkLabels[ride.id] ?? walkEstimate(for: ride)?.label {
            return label
        }
        if CoordinateCatalog.coordinate(for: ride) == nil { return nil }
        return latestOrigin == nil ? "Locating…" : nil
    }

    func updateLocation(_ fix: LocationFix?) {
        latestOrigin = fix?.coordinate
        latestPreferWalking = LocationContext.prefersWalkingTime(fix: fix)
        let estimates = RideWalkEstimator.estimates(
            rides: snapshot.rides,
            from: latestOrigin,
            preferWalkingTime: latestPreferWalking
        )
        latestWalkLabels = estimates.mapValues(\.label)
        latestWalkMinutes = estimates.mapValues(\.walkingMinutes)
        rebuildDisplayedList()
        refreshNavigationIfNeeded(origin: latestOrigin)
    }

    func setRideListScrolling(_ scrolling: Bool) {
        isRideListScrolling = scrolling
        if !scrolling, pendingDisplayRefresh {
            pendingDisplayRefresh = false
            rebuildDisplayedList(force: true)
        }
    }

    func filtersDidChange() {
        rebuildDisplayedList()
    }

    func selectMapRide(_ ride: Ride?) {
        mapSelectedRideID = ride?.id
    }

    func previewNavigation(to ride: Ride, origin: GeoCoordinate?) {
        navigation = NavigationController.preview(ride: ride, origin: origin, route: navigation.route)
        mapSelectedRideID = ride.id
        Task { await computeRoute(to: ride, origin: origin, startActive: false) }
    }

    func startNavigation(to ride: Ride, origin: GeoCoordinate?) {
        selectedTab = .map
        mapSelectedRideID = ride.id
        navigation = NavigationController.start(ride: ride, origin: origin, route: navigation.route)
        Task { await computeRoute(to: ride, origin: origin, startActive: true) }
    }

    func endNavigation() {
        navigation = NavigationController.end()
    }

    func ride(id: String?) -> Ride? {
        RideSelection.ride(id: id, in: snapshot.rides)
    }

    private func rebuildDisplayedList(force: Bool = false) {
        let nextSections = queriedSections
        let result = RideListDisplayStore.reduce(
            current: displayedList,
            nextSections: nextSections,
            walkLabels: latestWalkLabels,
            showThumbnails: showThumbnails,
            isScrolling: force ? false : isRideListScrolling
        )
        if result.heldForScroll {
            pendingDisplayRefresh = true
        }
        if result.didPublish || (force && displayedList.fingerprints != result.snapshot.fingerprints) {
            displayedList = result.snapshot
        } else if force, displayedList.sections.isEmpty {
            displayedList = result.snapshot
        }
    }

    private func computeRoute(to ride: Ride, origin: GeoCoordinate?, startActive: Bool) async {
        guard let origin, let destination = CoordinateCatalog.coordinate(for: ride) else {
            let fallbackOrigin = origin ?? DisneylandResortGeometry.mainStreetHub
            let destination = CoordinateCatalog.coordinate(for: ride) ?? DisneylandResortGeometry.center
            let plan = WalkingRouteFallback.plan(
                from: fallbackOrigin,
                to: destination,
                rideName: ride.name,
                land: ride.land
            )
            navigation = startActive
                ? NavigationController.start(ride: ride, origin: origin, route: plan)
                : NavigationController.preview(ride: ride, origin: origin, route: plan)
            return
        }
        let plan = await WalkingRouteService.plan(
            from: origin,
            to: destination,
            rideName: ride.name,
            land: ride.land
        )
        guard navigation.rideID == ride.id else { return }
        navigation = startActive
            ? NavigationController.start(ride: ride, origin: origin, route: plan)
            : NavigationController.update(
                session: NavigationController.preview(ride: ride, origin: origin, route: plan),
                origin: origin,
                destination: destination,
                route: plan
            )
    }

    private func refreshNavigationIfNeeded(origin: GeoCoordinate?) {
        guard navigation.isNavigating, let ride = ride(id: navigation.rideID) else { return }
        let destination = CoordinateCatalog.coordinate(for: ride)
        navigation = NavigationController.update(
            session: navigation,
            origin: origin,
            destination: destination,
            route: navigation.route
        )
        if NavigationController.shouldReroute(session: navigation, origin: origin) {
            Task { await computeRoute(to: ride, origin: origin, startActive: navigation.phase == .active || navigation.phase == .arrived) }
        }
    }
}
