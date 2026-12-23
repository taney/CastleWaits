import SwiftUI

@main
struct CastleWaitsApp: App {
    @StateObject private var model = AppModel()
    @AppStorage(AppThemeID.storageKey) private var themeRaw: String = AppThemeID.default.rawValue

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environment(\.castleTheme, CastleTheme.theme(for: AppThemeID(rawValue: themeRaw) ?? .default))
                .preferredColorScheme(.dark)
        }
    }
}
