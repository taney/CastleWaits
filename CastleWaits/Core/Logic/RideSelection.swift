import Foundation

enum RideSelection {
    static func ride(id: String?, in rides: [Ride]) -> Ride? {
        guard let id else { return nil }
        let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return rides.first(where: { $0.id == trimmed })
    }

    /// Prefer the latest snapshot copy so an open detail sheet stays current after refresh.
    static func resolved(_ ride: Ride, in rides: [Ride]) -> Ride {
        rides.first(where: { $0.id == ride.id }) ?? ride
    }
}
