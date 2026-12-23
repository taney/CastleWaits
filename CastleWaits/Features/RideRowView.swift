import SwiftUI

struct RideRowView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.castleTheme) private var theme
    var ride: Ride
    var showThumbnail: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button {
                model.toggleFavorite(ride)
            } label: {
                Image(systemName: model.favorites.contains(ride.id) ? "star.fill" : "star")
                    .foregroundStyle(model.favorites.contains(ride.id) ? theme.favorite : theme.textSecondary)
                    .font(.body)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(model.favorites.contains(ride.id) ? "Unpin favorite" : "Pin favorite")

            if showThumbnail {
                RideThumbnailView(ride: ride, size: 48)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(ride.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(2)
                HStack(spacing: 6) {
                    badge(ride.park.rawValue, color: theme.accent)
                    badge(ride.height.badge, color: theme.accentSoft)
                    Text(ride.land)
                        .font(.caption2)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)
            statusPill
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    private var statusPill: some View {
        Group {
            switch ride.status {
            case .operating:
                VStack(alignment: .trailing, spacing: 4) {
                    Text(waitText)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(waitColor)
                    HStack(spacing: 4) {
                        if ride.hasSingleRider {
                            badge("SR", color: theme.accentSoft)
                        }
                        if let lane = ride.lightningLane, lane.isAvailable {
                            badge(lane.kind == .individual ? "LL $" : "LL", color: theme.waitMedium)
                        }
                    }
                }
            case .down:
                badge("Down", color: theme.down)
            case .closed:
                badge("Closed", color: theme.closed)
            case .refurbishment:
                badge("Refurbishment", color: theme.refurbishment)
            case .unknown:
                badge("Unknown", color: theme.closed)
            }
        }
    }

    private var waitText: String {
        if let wait = ride.standbyWaitMinutes {
            return "\(wait) min"
        }
        return "Open"
    }

    private var waitColor: Color {
        switch WaitBand.band(for: ride.standbyWaitMinutes) {
        case .short: return theme.waitShort
        case .medium: return theme.waitMedium
        case .long: return theme.waitLong
        case .unknown: return theme.operating
        }
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption2.weight(.bold))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(color.opacity(0.18), in: Capsule())
            .foregroundStyle(color)
    }
}
