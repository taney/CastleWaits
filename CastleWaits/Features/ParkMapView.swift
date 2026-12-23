import MapKit
import SwiftUI

struct ParkMapView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: ParkLocationController
    @Environment(\.castleTheme) private var theme
    @State private var camera: MapCameraPosition = .region(Self.resortRegion)
    @State private var selectedRide: Ride?

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                mapLayer
                    .ignoresSafeArea()

                VStack(spacing: 10) {
                    parkPicker
                    simulationBar
                    Spacer()
                    if let ride = selectedRide ?? model.ride(id: model.mapSelectedRideID) {
                        RideMapCalloutView(
                            ride: RideSelection.resolved(ride, in: model.snapshot.rides),
                            onOpenDetails: { selectedRide = RideSelection.resolved(ride, in: model.snapshot.rides) },
                            onNavigate: {
                                model.startNavigation(to: ride, origin: location.effectiveFix?.coordinate)
                            }
                        )
                    }
                    if model.navigation.isActive {
                        navigationBanner
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 10)

                mapControls
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                    .padding(.trailing, 12)
                    .padding(.top, 120)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .background(theme.background.ignoresSafeArea())
        .sheet(item: $selectedRide) { ride in
            NavigationStack {
                RideDetailView(ride: ride)
            }
            .environmentObject(model)
            .environmentObject(location)
            .environment(\.castleTheme, theme)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(theme.background)
        }
        .onAppear {
            recenter(animated: false)
        }
        .onChange(of: model.mapParkFilter) { _, _ in
            recenter(animated: true)
        }
        .onChange(of: model.navigation.rideID) { _, rideID in
            if let rideID, let ride = model.ride(id: rideID) {
                focusNavigation(on: ride)
            }
        }
        .onChange(of: location.effectiveFix) { _, _ in
            model.updateLocation(location.effectiveFix)
            if model.navigation.isActive {
                followUser()
            }
        }
    }

    private var mapLayer: some View {
        Map(position: $camera, interactionModes: .all) {
            if location.simulatedAnchor == .off {
                UserAnnotation()
            } else if let fix = location.effectiveFix {
                Annotation("You", coordinate: fix.coordinate.clCoordinate) {
                    simulatedUserPin
                }
            }

            ForEach(model.mapRides) { ride in
                if let coordinate = CoordinateCatalog.coordinate(for: ride) {
                    Annotation(ride.name, coordinate: coordinate.clCoordinate, anchor: .bottom) {
                        RideWaitPin(ride: ride, selected: model.mapSelectedRideID == ride.id)
                            .onTapGesture {
                                model.selectMapRide(ride)
                                model.previewNavigation(to: ride, origin: location.effectiveFix?.coordinate)
                            }
                    }
                }
            }

            if let route = model.navigation.route, route.coordinates.count >= 2 {
                MapPolyline(coordinates: route.coordinates.map(\.clCoordinate))
                    .stroke(theme.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
            }
        }
        .mapStyle(mapStyle)
        .mapControls {
            MapCompass()
            MapScaleView()
        }
    }

    private var mapStyle: MapStyle {
        switch model.mapStyle {
        case .standard: return .standard(elevation: .realistic, pointsOfInterest: .excludingAll)
        case .hybrid: return .hybrid(elevation: .realistic, pointsOfInterest: .excludingAll)
        case .imagery: return .imagery(elevation: .realistic)
        }
    }

    private var parkPicker: some View {
        Picker("Park", selection: $model.mapParkFilter) {
            ForEach(ParkFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var simulationBar: some View {
        if location.shouldOfferSimulation {
            SimulateParkLocationBar()
        }
    }

    private var mapControls: some View {
        VStack(spacing: 10) {
            Button {
                recenter(animated: true)
            } label: {
                Image(systemName: "location.fill")
                    .font(.headline)
                    .frame(width: 42, height: 42)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .accessibilityLabel("Locate Me")

            Menu {
                ForEach(ParkMapStyle.allCases) { style in
                    Button(style.title) { model.mapStyle = style }
                }
            } label: {
                Image(systemName: "map")
                    .font(.headline)
                    .frame(width: 42, height: 42)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .accessibilityLabel("Map style")
        }
        .foregroundStyle(theme.starlight)
    }

    private var simulatedUserPin: some View {
        VStack(spacing: 2) {
            Circle()
                .fill(theme.accent)
                .frame(width: 16, height: 16)
                .overlay(Circle().stroke(.white, lineWidth: 3))
            Text("You")
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(.ultraThinMaterial, in: Capsule())
        }
    }

    private var navigationBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.navigation.phase == .arrived ? "Arrived" : "Walking to \(model.navigation.rideName ?? "ride")")
                    .font(.subheadline.weight(.semibold))
                if let route = model.navigation.route {
                    Text("\(route.walkingMinutes) min · \(WalkingEstimator.formatDistance(route.distanceMeters))")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }
            }
            Spacer()
            Button("End Navigation") {
                model.endNavigation()
            }
            .font(.caption.weight(.bold))
        }
        .padding(12)
        .background(theme.surface.opacity(0.94), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func recenter(animated: Bool) {
        let cameraRegion: MKCoordinateRegion
        if let fix = location.effectiveFix, WalkingEstimator.isNearResort(fix.coordinate) || fix.isSimulated {
            cameraRegion = MKCoordinateRegion(
                center: fix.coordinate.clCoordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
            )
        } else {
            cameraRegion = parkRegion(for: model.mapParkFilter)
        }
        if animated {
            withAnimation { camera = .region(cameraRegion) }
        } else {
            camera = .region(cameraRegion)
        }
    }

    private func followUser() {
        guard let fix = location.effectiveFix else { return }
        camera = .region(
            MKCoordinateRegion(
                center: fix.coordinate.clCoordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.006, longitudeDelta: 0.006)
            )
        )
    }

    private func focusNavigation(on ride: Ride) {
        guard let destination = CoordinateCatalog.coordinate(for: ride) else { return }
        if let origin = location.effectiveFix?.coordinate {
            let center = GeoCoordinate(
                latitude: (origin.latitude + destination.latitude) / 2,
                longitude: (origin.longitude + destination.longitude) / 2
            )
            camera = .region(
                MKCoordinateRegion(
                    center: center.clCoordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
                )
            )
        } else {
            camera = .region(
                MKCoordinateRegion(
                    center: destination.clCoordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.008, longitudeDelta: 0.008)
                )
            )
        }
    }

    private func parkRegion(for filter: ParkFilter) -> MKCoordinateRegion {
        switch filter {
        case .disneyland:
            return MKCoordinateRegion(
                center: DisneylandResortGeometry.disneylandCenter.clCoordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
            )
        case .californiaAdventure:
            return MKCoordinateRegion(
                center: DisneylandResortGeometry.californiaAdventureCenter.clCoordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
            )
        case .both:
            return Self.resortRegion
        }
    }

    private static let resortRegion = MKCoordinateRegion(
        center: DisneylandResortGeometry.center.clCoordinate,
        span: MKCoordinateSpan(latitudeDelta: 0.018, longitudeDelta: 0.018)
    )
}

struct RideWaitPin: View {
    @Environment(\.castleTheme) private var theme
    var ride: Ride
    var selected: Bool

    var body: some View {
        VStack(spacing: 2) {
            Text(pinText)
                .font(.caption2.weight(.bold).monospacedDigit())
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(pinColor, in: Capsule())
                .foregroundStyle(.white)
                .overlay(
                    Capsule().stroke(selected ? Color.white : Color.white.opacity(0.35), lineWidth: selected ? 2 : 1)
                )
            Image(systemName: "triangle.fill")
                .font(.system(size: 7))
                .foregroundStyle(pinColor)
                .rotationEffect(.degrees(180))
                .offset(y: -3)
        }
        .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
        .accessibilityLabel("\(ride.name), \(pinText)")
    }

    private var pinText: String {
        switch ride.status {
        case .operating:
            if let wait = ride.standbyWaitMinutes { return "\(wait)m" }
            return "Open"
        case .down: return "Down"
        case .closed: return "Closed"
        case .refurbishment: return "Refurb"
        case .unknown: return "—"
        }
    }

    private var pinColor: Color {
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
}

struct SimulateParkLocationBar: View {
    @EnvironmentObject private var location: ParkLocationController
    @Environment(\.castleTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(location.isOffSite && location.simulatedAnchor == .off
                 ? "You're away from the resort. Simulate a park location to preview walking times."
                 : "Simulated park location")
                .font(.caption)
                .foregroundStyle(theme.textSecondary)
            Picker("Simulate Park Location", selection: Binding(
                get: { location.simulatedAnchor },
                set: { location.setSimulatedAnchor($0) }
            )) {
                ForEach(SimulatedParkAnchor.allCases) { anchor in
                    Text(anchor.title).tag(anchor)
                }
            }
            .pickerStyle(.menu)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
