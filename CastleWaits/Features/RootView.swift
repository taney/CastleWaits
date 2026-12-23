import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: ParkLocationController
    @Environment(\.castleTheme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false
    @State private var showFilters = false

    var body: some View {
        TabView(selection: $model.selectedTab) {
            waitsTab
                .tabItem { Label("Waits", systemImage: "list.bullet") }
                .tag(AppTab.waits)

            mapTab
                .tabItem { Label("Map", systemImage: "map") }
                .tag(AppTab.map)
        }
        .tint(theme.accent)
        .background(theme.background.ignoresSafeArea())
        .task {
            model.start()
            location.start()
            model.updateLocation(location.effectiveFix)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.handleSceneBecameActive()
                location.start()
            }
        }
        .onChange(of: location.effectiveFix) { _, fix in
            model.updateLocation(fix)
        }
        .onChange(of: location.simulatedAnchor) { _, _ in
            model.updateLocation(location.effectiveFix)
        }
        .onChange(of: model.navigation.phase) { _, phase in
            location.setNavigating(phase == .active)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(model)
                .environmentObject(location)
                .environment(\.castleTheme, theme)
        }
        .sheet(isPresented: $showFilters) {
            FilterSheet()
                .environmentObject(model)
                .environment(\.castleTheme, theme)
                .presentationDetents([.medium, .large])
        }
    }

    private var waitsTab: some View {
        NavigationStack {
            RideListView(showFilters: $showFilters)
                .navigationTitle("CastleWaits")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape.fill")
                        }
                        .accessibilityLabel("Settings")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task { await model.refresh(force: true) }
                        } label: {
                            if model.isRefreshing {
                                ProgressView()
                            } else {
                                Image(systemName: "arrow.clockwise")
                            }
                        }
                        .accessibilityLabel("Refresh")
                    }
                }
                .toolbarBackground(theme.background.opacity(0.92), for: .navigationBar)
        }
    }

    private var mapTab: some View {
        NavigationStack {
            ParkMapView()
                .navigationTitle("Park Map")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape.fill")
                        }
                        .accessibilityLabel("Settings")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            Task { await model.refresh(force: true) }
                        } label: {
                            if model.isRefreshing {
                                ProgressView()
                            } else {
                                Image(systemName: "arrow.clockwise")
                            }
                        }
                        .accessibilityLabel("Refresh")
                    }
                }
                .toolbarBackground(.hidden, for: .navigationBar)
        }
    }
}
