import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: ParkLocationController
    @Environment(\.castleTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppThemeID.storageKey) private var themeRaw: String = AppThemeID.default.rawValue
    @AppStorage(SettingsKeys.showThumbnails) private var showThumbnails = true
    @AppStorage(SettingsKeys.autoRefresh) private var autoRefresh = true
    @State private var cacheStats = RideThumbnailCacheStats.empty
    @State private var isClearingCache = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Theme", selection: $themeRaw) {
                        ForEach(AppThemeID.allCases) { themeID in
                            Text(themeID.displayName).tag(themeID.rawValue)
                        }
                    }
                    Toggle("Show Ride Thumbnails", isOn: $showThumbnails)
                }
                Section("Image Cache") {
                    labeled("Cached thumbnails", cacheStats.summary)
                    Button("Clear Image Cache", role: .destructive) {
                        Task { await clearImageCache() }
                    }
                    .disabled(isClearingCache || cacheStats.imageCount == 0)
                }
                Section("Refresh") {
                    Toggle("Auto-refresh every 5 minutes", isOn: $autoRefresh)
                    Button("Refresh now") {
                        Task { await model.refresh(force: true) }
                    }
                }
                Section("Park Location") {
                    Picker("Simulate Park Location", selection: Binding(
                        get: { location.simulatedAnchor },
                        set: { location.setSimulatedAnchor($0) }
                    )) {
                        ForEach(SimulatedParkAnchor.allCases) { anchor in
                            Text(anchor.title).tag(anchor)
                        }
                    }
                    Text("Use a simulated pin to preview walking times and directions when you are away from Disneyland Resort. Live GPS uses precise location while the app is open.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Section("Map") {
                    Picker("Map Style", selection: $model.mapStyle) {
                        ForEach(ParkMapStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                }
                Section("About") {
                    labeled("Version", AppVersion.fromBundle())
                    Text("CastleWaits is an unofficial companion for Disneyland Resort wait times. It is not affiliated with The Walt Disney Company.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Link("Powered by ThemeParks.wiki", destination: URL(string: "https://www.themeparks.wiki/")!)
                    Link("Powered by Queue-Times.com", destination: URL(string: "https://queue-times.com/")!)
                    Text("Powered by ThemeParks.wiki & Queue-Times.com")
                        .font(.footnote.weight(.semibold))
                    Text("Ride photos come from Wikipedia and Wikimedia Commons.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(theme.background)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onChange(of: showThumbnails) { _, newValue in
            model.showThumbnails = newValue
        }
        .onChange(of: autoRefresh) { _, newValue in
            model.autoRefreshEnabled = newValue
        }
        .task {
            cacheStats = await ThumbnailCache.stats()
        }
    }

    private func labeled(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }

    private func clearImageCache() async {
        isClearingCache = true
        await ThumbnailCache.clear()
        cacheStats = await ThumbnailCache.stats()
        isClearingCache = false
    }
}
