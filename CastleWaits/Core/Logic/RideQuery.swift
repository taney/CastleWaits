import Foundation

enum RideQuery {
    static func apply(
        rides: [Ride],
        parkFilter: ParkFilter,
        statusFilter: StatusFilter,
        riderHeight: RiderHeightFilter,
        search: String,
        sort: RideSort,
        grouping: RideGrouping,
        favorites: Set<String>,
        walkMinutesByRideID: [String: Int] = [:]
    ) -> [RideSection] {
        let trimmed = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let needle = NameNormalizer.normalize(trimmed)

        var filtered = rides.filter { ride in
            guard parkFilter.matches(ride.park) else { return false }
            guard statusFilter.matches(ride.status) else { return false }
            guard riderHeight.matches(ride.height) else { return false }
            if needle.isEmpty { return true }
            let name = NameNormalizer.normalize(ride.name)
            let land = NameNormalizer.normalize(ride.land)
            return name.contains(needle) || land.contains(needle)
        }

        filtered = filtered.map { ride in
            var copy = ride
            copy.isFavorite = favorites.contains(ride.id) || favorites.contains(ride.matchKey)
            return copy
        }

        let favoritesFirst = filtered.sorted { lhs, rhs in
            if lhs.isFavorite != rhs.isFavorite { return lhs.isFavorite && !rhs.isFavorite }
            return compare(lhs, rhs, sort: sort, walkMinutesByRideID: walkMinutesByRideID)
        }

        switch grouping {
        case .none:
            return [RideSection(id: "all", title: "", rides: favoritesFirst)]
        case .park:
            return ParkID.allCases.compactMap { park in
                let items = favoritesFirst.filter { $0.park == park }
                guard !items.isEmpty else { return nil }
                return RideSection(id: park.rawValue, title: park.displayName, rides: items)
            }
        case .status:
            let order: [RideStatus] = [.operating, .down, .closed, .refurbishment, .unknown]
            return order.compactMap { status in
                let items = favoritesFirst.filter { $0.status == status }
                guard !items.isEmpty else { return nil }
                return RideSection(id: status.rawValue, title: status.displayName, rides: items)
            }
        case .height:
            return HeightCatalog.groupedOrder.compactMap { title in
                let items = favoritesFirst.filter { $0.height.groupTitle == title }
                guard !items.isEmpty else { return nil }
                return RideSection(id: title, title: title, rides: items)
            }
        }
    }

    static func compare(
        _ lhs: Ride,
        _ rhs: Ride,
        sort: RideSort,
        walkMinutesByRideID: [String: Int] = [:]
    ) -> Bool {
        switch sort {
        case .nameAscending:
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        case .walkTimeAscending:
            return walkCompare(lhs, rhs, walkMinutesByRideID: walkMinutesByRideID)
        case .status:
            if lhs.status.sortRank != rhs.status.sortRank {
                return lhs.status.sortRank < rhs.status.sortRank
            }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        case .waitAscending:
            return waitCompare(lhs, rhs, ascending: true)
        case .waitDescending:
            return waitCompare(lhs, rhs, ascending: false)
        }
    }

    private static func waitCompare(_ lhs: Ride, _ rhs: Ride, ascending: Bool) -> Bool {
        let leftOperating = lhs.status == .operating
        let rightOperating = rhs.status == .operating
        if leftOperating != rightOperating {
            return leftOperating && !rightOperating
        }
        let left = sortableWait(lhs)
        let right = sortableWait(rhs)
        if left != right {
            return ascending ? left < right : left > right
        }
        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }

    private static func sortableWait(_ ride: Ride) -> Int {
        if ride.status == .operating, let wait = ride.standbyWaitMinutes {
            return wait
        }
        return 0
    }

    private static func walkCompare(
        _ lhs: Ride,
        _ rhs: Ride,
        walkMinutesByRideID: [String: Int]
    ) -> Bool {
        let left = walkMinutesByRideID[lhs.id]
        let right = walkMinutesByRideID[rhs.id]
        switch (left, right) {
        case let (l?, r?) where l != r:
            return l < r
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        default:
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }
}
