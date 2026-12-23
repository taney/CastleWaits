import SwiftUI

struct RideDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.castleTheme) private var theme
    var ride: Ride

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                hero
                titleBlock
                statusCard
                queueCard
                heightCard
                sourceCard
            }
            .padding(20)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle(ride.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    model.toggleFavorite(ride)
                } label: {
                    Image(systemName: model.favorites.contains(ride.id) ? "star.fill" : "star")
                }
            }
        }
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            RideThumbnailView(ride: ride, size: 220, fillsWidth: true)
                .frame(maxWidth: .infinity)
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            LinearGradient(colors: [.clear, theme.background.opacity(0.75)], startPoint: .center, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 220)
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(ride.name)
                .font(.title2.weight(.bold))
                .foregroundStyle(theme.textPrimary)
            Text("\(ride.park.displayName) · \(ride.land)")
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var statusCard: some View {
        card("Status") {
            labeled("Current", ride.status.displayName)
            labeled("Standby wait", waitLabel)
            labeled("Winning source", ride.winningSource.rawValue)
            labeled("Last updated", "\(ISO8601.formatDateTimePT(ride.lastUpdated)) PT")
        }
    }

    private var queueCard: some View {
        card("Queues") {
            labeled("Standby", waitLabel)
            if ride.hasSingleRider {
                labeled("Single Rider", ride.singleRiderWaitMinutes.map { "\($0) min" } ?? "Available")
            } else {
                labeled("Single Rider", "Not offered")
            }
            if let lane = ride.lightningLane {
                labeled(lane.kind == .individual ? "Lightning Lane (paid)" : "Lightning Lane", lightningLabel(lane))
            } else {
                labeled("Lightning Lane", "Not reported")
            }
        }
    }

    private var heightCard: some View {
        card("Height requirement") {
            labeled("Minimum", ride.height.minimumInches.map { "\($0)\" (\(ride.height.centimeters ?? 0) cm)+" } ?? "Any height")
            if let notes = ride.height.notes {
                Text(notes)
                    .font(.subheadline)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private var sourceCard: some View {
        card("Sources") {
            labeled("ThemeParks.wiki", themeParksLine)
            labeled("Queue-Times.com", queueTimesLine)
            labeled("Displayed wait/status from", ride.winningSource.rawValue)
            Text("Refurbishment, Single Rider, and Lightning Lane stay with ThemeParks.wiki when that feed reports them.")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var waitLabel: String {
        if ride.status != .operating { return ride.status.displayName }
        if let wait = ride.standbyWaitMinutes { return "\(wait) min" }
        return "Open"
    }

    private var themeParksLine: String {
        let stamp = ISO8601.formatDateTimePT(ride.themeParksLastUpdated)
        let status = ride.themeParksStatus?.displayName ?? "—"
        let wait = ride.themeParksWaitMinutes.map { "\($0) min" } ?? "—"
        return "\(status) · \(wait) · \(stamp) PT"
    }

    private var queueTimesLine: String {
        let stamp = ISO8601.formatDateTimePT(ride.queueTimesLastUpdated)
        let open = ride.queueTimesIsOpen.map { $0 ? "Open" : "Closed" } ?? "—"
        let wait = ride.queueTimesWaitMinutes.map { "\($0) min" } ?? "—"
        return "\(open) · \(wait) · \(stamp) PT"
    }

    private func lightningLabel(_ lane: LightningLaneInfo) -> String {
        var parts: [String] = [lane.state ?? "Unknown"]
        if let start = lane.returnStart {
            parts.append(ISO8601.formatTimePT(start) + "–" + ISO8601.formatTimePT(lane.returnEnd) + " PT")
        }
        if let price = lane.priceFormatted {
            parts.append(price)
        }
        return parts.joined(separator: " · ")
    }

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundStyle(theme.accentSoft)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .foregroundStyle(theme.textSecondary)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(theme.textPrimary)
        }
        .font(.subheadline)
    }
}
