import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.castleTheme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false
    @State private var showFilters = false

    var body: some View {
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
        .background(theme.background.ignoresSafeArea())
        .task { model.start() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.handleSceneBecameActive()
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(model)
                .environment(\.castleTheme, theme)
        }
        .sheet(isPresented: $showFilters) {
            FilterSheet()
                .environmentObject(model)
                .environment(\.castleTheme, theme)
                .presentationDetents([.medium, .large])
        }
    }
}
