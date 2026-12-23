import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.castleTheme) private var theme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var showSettings = false
    @State private var showFilters = false

    var body: some View {
        GeometryReader { proxy in
            let wide = horizontalSizeClass == .regular || proxy.size.width >= 700
            ZStack {
                theme.background.ignoresSafeArea()
                if wide {
                    NavigationSplitView {
                        listColumn
                    } detail: {
                        if let ride = model.selectedRide {
                            RideDetailView(ride: ride)
                        } else {
                            detailPlaceholder
                        }
                    }
                    .navigationSplitViewStyle(.balanced)
                } else {
                    NavigationStack {
                        listColumn
                            .navigationDestination(for: String.self) { id in
                                if let ride = model.snapshot.rides.first(where: { $0.id == id }) {
                                    RideDetailView(ride: ride)
                                }
                            }
                    }
                }
            }
        }
        .task { model.start() }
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

    private var listColumn: some View {
        RideListView(showSettings: $showSettings, showFilters: $showFilters)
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

    private var detailPlaceholder: some View {
        VStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.largeTitle)
                .foregroundStyle(theme.accent)
            Text("Select a ride")
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.textPrimary)
            Text("Wait times, Lightning Lane, and height details appear here.")
                .font(.subheadline)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
    }
}
