import MapKit
import SwiftUI

struct RideDetailView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: ParkLocationController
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
                navigationCard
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
        .task {
            model.previewNavigation(to: liveRide, origin: location.effectiveFix?.coordinate)
        }
        .onChange(of: location.effectiveFix) { _, fix in
            model.updateLocation(fix)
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

    private var navigationCard: some View {
        card("How to get there") {
            if let destination = CoordinateCatalog.coordinate(for: liveRide) {
                Map(position: .constant(detailCamera(destination: destination))) {
                    if let origin = location.effectiveFix?.coordinate {
                        Annotation("You", coordinate: origin.clCoordinate) {
                            Circle()
                                .fill(theme.accent)
                                .frame(width: 12, height: 12)
                                .overlay(Circle().stroke(.white, lineWidth: 2))
                        }
                    }
                    Annotation(liveRide.name, coordinate: destination.clCoordinate) {
                        RideWaitPin(ride: liveRide, selected: true)
                    }
                    if let route = model.navigation.route, model.navigation.rideID == liveRide.id, route.coordinates.count >= 2 {
                        MapPolyline(coordinates: route.coordinates.map(\.clCoordinate))
                            .stroke(theme.accent, lineWidth: 4)
                    }
                }
                .mapStyle(.standard(pointsOfInterest: .excludingAll))
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .allowsHitTesting(false)
            }

            labeled("Walking time", model.walkLabel(for: liveRide) ?? "Enable location or simulate a park pin")
            if let estimate = model.walkEstimate(for: liveRide) {
                labeled("Distance", WalkingEstimator.formatDistance(estimate.distanceMeters))
            }
            if location.effectiveFix?.isSimulated == true {
                labeled("Starting from", location.simulatedAnchor.title)
            }

            if let route = model.navigation.route, model.navigation.rideID == liveRide.id {
                if route.isFallback {
                    Text("Apple Maps could not route this interior walkway, so CastleWaits is using compass and pathway guidance.")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }
                ForEach(route.steps) { step in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "figure.walk")
                            .foregroundStyle(theme.accentSoft)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.instruction)
                                .foregroundStyle(theme.textPrimary)
                            Text(WalkingEstimator.formatDistance(step.distanceMeters))
                                .font(.caption)
                                .foregroundStyle(theme.textSecondary)
                        }
                    }
                    .font(.subheadline)
                }
            }

            HStack {
                Button(model.navigation.isActive && model.navigation.rideID == liveRide.id ? "End Navigation" : "Navigate") {
                    if model.navigation.isActive && model.navigation.rideID == liveRide.id {
                        model.endNavigation()
                    } else {
                        model.startNavigation(to: liveRide, origin: location.effectiveFix?.coordinate)
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)

                Button("Open in Apple Maps") {
                    openInAppleMaps()
                }
                .buttonStyle(.bordered)
            }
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

    private func detailCamera(destination: GeoCoordinate) -> MapCameraPosition {
        if let origin = location.effectiveFix?.coordinate {
            let center = CLLocationCoordinate2D(
                latitude: (origin.latitude + destination.latitude) / 2,
                longitude: (origin.longitude + destination.longitude) / 2
            )
            return .region(MKCoordinateRegion(center: center, span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)))
        }
        return .region(
            MKCoordinateRegion(
                center: destination.clCoordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
            )
        )
    }

    private func openInAppleMaps() {
        guard let destination = CoordinateCatalog.coordinate(for: liveRide) else { return }
        let destinationItem = MKMapItem(placemark: MKPlacemark(coordinate: destination.clCoordinate))
        destinationItem.name = liveRide.name
        if let origin = location.effectiveFix?.coordinate {
            let source = MKMapItem(placemark: MKPlacemark(coordinate: origin.clCoordinate))
            source.name = location.effectiveFix?.isSimulated == true ? location.simulatedAnchor.title : "Current Location"
            MKMapItem.openMaps(
                with: [source, destinationItem],
                launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking]
            )
        } else {
            destinationItem.openInMaps(launchOptions: [
                MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking
            ])
        }
    }
}
