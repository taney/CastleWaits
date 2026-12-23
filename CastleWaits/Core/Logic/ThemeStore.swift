import Foundation

enum AppThemeID: String, CaseIterable, Identifiable, Codable, Sendable {
    case castleNight
    case fantasyland
    case tomorrowland
    case hauntedMansion
    case mainStreetClassic

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .castleNight: return "Castle Night"
        case .fantasyland: return "Fantasyland"
        case .tomorrowland: return "Tomorrowland"
        case .hauntedMansion: return "Haunted Mansion"
        case .mainStreetClassic: return "Main Street Classic"
        }
    }

    static let storageKey = "castlewaits.appearance.theme"
    static let `default`: AppThemeID = .castleNight
}

enum ThemeStore {
    static func load(from defaults: UserDefaults = .standard) -> AppThemeID {
        guard let raw = defaults.string(forKey: AppThemeID.storageKey),
              let theme = AppThemeID(rawValue: raw) else {
            return .default
        }
        return theme
    }

    static func save(_ theme: AppThemeID, to defaults: UserDefaults = .standard) {
        defaults.set(theme.rawValue, forKey: AppThemeID.storageKey)
    }
}

enum SettingsKeys {
    static let showThumbnails = "castlewaits.settings.showThumbnails"
    static let autoRefresh = "castlewaits.settings.autoRefresh"
    static let favorites = "castlewaits.favorites"
    static let simulatedParkAnchor = "castlewaits.location.simulatedParkAnchor"
}
