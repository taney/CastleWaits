import SwiftUI

struct RideRowView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.castleTheme) private var theme
    var ride: Ride
    var walkLabel: String? = nil
    var showThumbnail: Bool
    var usesCardChrome: Bool = false
    var onSelect: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button {
                model.toggleFavorite(ride)
            } label: {
                Image(systemName: model.favorites.contains(ride.id) ? "star.fill" : "star")
                    .foregroundStyle(model.favorites.contains(ride.id) ? theme.favorite : theme.textSecondary)
                    .font(.body)
                    .frame(width: 28, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(model.favorites.contains(ride.id) ? "Unpin favorite" : "Pin favorite")

            Button(action: onSelect) {
                HStack(alignment: .center, spacing: 10) {
                    if showThumbnail {
                        RideThumbnailView(ride: ride, size: usesCardChrome ? 44 : 48)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(ride.name)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(usesCardChrome ? 1 : 2)
                            .multilineTextAlignment(.leading)
                        HStack(spacing: 6) {
                            badge(ride.park.rawValue, color: theme.accent)
                            badge(ride.height.badge, color: theme.accentSoft)
                            Text(ride.land)
                                .font(.caption2)
                                .foregroundStyle(theme.textSecondary)
                                .lineLimit(1)
                            if let walkLabel {
                                Text(walkLabel)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(theme.accentSoft)
                                    .lineLimit(1)
                            }
                        }
                    }

                    Spacer(minLength: 8)
                    statusPill
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(accessibilitySummary)
            .accessibilityHint("Shows wait time, Lightning Lane, and height details")
        }
        .padding(.horizontal, usesCardChrome ? 10 : 4)
        .padding(.vertical, usesCardChrome ? 8 : 6)
        .background {
            if usesCardChrome {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(theme.stroke, lineWidth: 1)
                    )
            }
        }
        .contentShape(Rectangle())
    }

    private var accessibilitySummary: String {
        if let walkLabel {
            return "\(ride.name), \(ride.park.displayName), \(waitAccessibility), \(walkLabel)"
        }
        return "\(ride.name), \(ride.park.displayName), \(waitAccessibility)"
    }

    private var waitAccessibility: String {
        if ride.status != .operating { return ride.status.displayName }
        if let wait = ride.standbyWaitMinutes { return "\(wait) minute wait" }
        return "Open"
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
