import SwiftUI

struct RideDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.castleTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    var ride: Ride

    private var liveRide: Ride {
        RideSelection.resolved(ride, in: model.snapshot.rides)
    }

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
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle(liveRide.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    model.toggleFavorite(liveRide)
                } label: {
                    Image(systemName: model.favorites.contains(liveRide.id) ? "star.fill" : "star")
                }
                .accessibilityLabel(model.favorites.contains(liveRide.id) ? "Unpin favorite" : "Pin favorite")
            }
        }
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            RideThumbnailView(ride: liveRide, size: 220, fillsWidth: true)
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
            Text(liveRide.name)
                .font(.title2.weight(.bold))
                .foregroundStyle(theme.textPrimary)
            Text("\(liveRide.park.displayName) · \(liveRide.land)")
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var statusCard: some View {
        card("Status") {
            labeled("Current", liveRide.status.displayName)
            labeled("Standby wait", waitLabel)
            labeled("Winning source", liveRide.winningSource.rawValue)
            labeled("Last updated", "\(ISO8601.formatDateTimePT(liveRide.lastUpdated)) PT")
        }
    }

    private var queueCard: some View {
        card("Queues") {
            labeled("Standby", waitLabel)
            if liveRide.hasSingleRider {
                labeled("Single Rider", liveRide.singleRiderWaitMinutes.map { "\($0) min" } ?? "Available")
            } else {
                labeled("Single Rider", "Not offered")
            }
            if let lane = liveRide.lightningLane {
                labeled(lane.kind == .individual ? "Lightning Lane (paid)" : "Lightning Lane", lightningLabel(lane))
            } else {
                labeled("Lightning Lane", "Not reported")
            }
        }
    }

    private var heightCard: some View {
        card("Height requirement") {
            labeled("Minimum", liveRide.height.minimumInches.map { "\($0)\" (\(liveRide.height.centimeters ?? 0) cm)+" } ?? "Any height")
            if let notes = liveRide.height.notes {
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
            labeled("Displayed wait/status from", liveRide.winningSource.rawValue)
            Text("Refurbishment, Single Rider, and Lightning Lane stay with ThemeParks.wiki when that feed reports them.")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var waitLabel: String {
        if liveRide.status != .operating { return liveRide.status.displayName }
        if let wait = liveRide.standbyWaitMinutes { return "\(wait) min" }
        return "Open"
    }

    private var themeParksLine: String {
        let stamp = ISO8601.formatDateTimePT(liveRide.themeParksLastUpdated)
        let status = liveRide.themeParksStatus?.displayName ?? "—"
        let wait = liveRide.themeParksWaitMinutes.map { "\($0) min" } ?? "—"
        return "\(status) · \(wait) · \(stamp) PT"
    }

    private var queueTimesLine: String {
        let stamp = ISO8601.formatDateTimePT(liveRide.queueTimesLastUpdated)
        let open = liveRide.queueTimesIsOpen.map { $0 ? "Open" : "Closed" } ?? "—"
        let wait = liveRide.queueTimesWaitMinutes.map { "\($0) min" } ?? "—"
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
