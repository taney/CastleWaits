import SwiftUI

struct RideMapCalloutView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: ParkLocationController
    @Environment(\.castleTheme) private var theme
    var ride: Ride
    var onOpenDetails: () -> Void
    var onNavigate: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(ride.name)
                        .font(.headline)
                        .foregroundStyle(theme.textPrimary)
                    Text("\(ride.park.shortName) · \(ride.land)")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer()
                statusPill
            }

            HStack(spacing: 12) {
                labeled("Height", ride.height.badge)
                labeled("Walk", model.walkLabel(for: ride) ?? "Location needed")
                if let estimate = model.walkEstimate(for: ride) {
                    labeled("Distance", WalkingEstimator.formatDistance(estimate.distanceMeters))
                }
            }

            HStack {
                Button("Details", action: onOpenDetails)
                    .buttonStyle(.bordered)
                Spacer()
                Button("Navigate", action: onNavigate)
                    .buttonStyle(.borderedProminent)
                    .tint(theme.accent)
            }
        }
        .padding(14)
        .background(theme.surface.opacity(0.96), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(theme.stroke, lineWidth: 1)
        )
    }

    private var statusPill: some View {
        Text(statusText)
            .font(.caption.weight(.bold))
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(statusColor.opacity(0.2), in: Capsule())
            .foregroundStyle(statusColor)
    }

    private var statusText: String {
        if ride.status != .operating { return ride.status.displayName }
        if let wait = ride.standbyWaitMinutes { return "\(wait) min" }
        return "Open"
    }

    private var statusColor: Color {
        switch ride.status {
        case .operating:
            switch WaitBand.band(for: ride.standbyWaitMinutes) {
            case .short: return theme.waitShort
            case .medium: return theme.waitMedium
            case .long: return theme.waitLong
            case .unknown: return theme.operating
            }
        case .down: return theme.down
        case .closed: return theme.closed
        case .refurbishment: return theme.refurbishment
        case .unknown: return theme.closed
        }
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(theme.textSecondary)
            Text(value)
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.textPrimary)
        }
    }
}
