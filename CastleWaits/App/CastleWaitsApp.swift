import SwiftUI

@main
struct CastleWaitsApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var location = ParkLocationController()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppThemeID.storageKey) private var themeRaw: String = AppThemeID.default.rawValue

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(location)
                .environment(\.castleTheme, CastleTheme.theme(for: AppThemeID(rawValue: themeRaw) ?? .default))
                .preferredColorScheme(.dark)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        model.handleSceneBecameActive()
                    }
                }
        }
    }
}
