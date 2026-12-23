import SwiftUI

struct CastleTheme: Equatable {
    var id: AppThemeID
    var background: Color
    var backgroundSecondary: Color
    var surface: Color
    var surfaceElevated: Color
    var accent: Color
    var accentSoft: Color
    var starlight: Color
    var textPrimary: Color
    var textSecondary: Color
    var stroke: Color
    var operating: Color
    var down: Color
    var closed: Color
    var refurbishment: Color
    var waitShort: Color
    var waitMedium: Color
    var waitLong: Color
    var favorite: Color

    static func theme(for id: AppThemeID) -> CastleTheme {
        switch id {
        case .castleNight: return .castleNight
        case .fantasyland: return .fantasyland
        case .tomorrowland: return .tomorrowland
        case .hauntedMansion: return .hauntedMansion
        case .mainStreetClassic: return .mainStreetClassic
        }
    }

    static let castleNight = CastleTheme(
        id: .castleNight,
        background: Color(hex: 0x070B18),
        backgroundSecondary: Color(hex: 0x0D1430),
        surface: Color(hex: 0x141C38),
        surfaceElevated: Color(hex: 0x1C274C),
        accent: Color(hex: 0x5B8CFF),
        accentSoft: Color(hex: 0x8EAEFF),
        starlight: Color(hex: 0xE8EEFF),
        textPrimary: Color(hex: 0xF4F7FF),
        textSecondary: Color(hex: 0xA9B6D3),
        stroke: Color(hex: 0x2A3A68),
        operating: Color(hex: 0x3DDCB0),
        down: Color(hex: 0xF0A0B4),
        closed: Color(hex: 0x8B95B0),
        refurbishment: Color(hex: 0xC4B5FD),
        waitShort: Color(hex: 0x2DD4BF),
        waitMedium: Color(hex: 0x8B7CFF),
        waitLong: Color(hex: 0xE85A9B),
        favorite: Color(hex: 0xD7DEEE)
    )

    static let fantasyland = CastleTheme(
        id: .fantasyland,
        background: Color(hex: 0x16122A),
        backgroundSecondary: Color(hex: 0x221A3D),
        surface: Color(hex: 0x2C2450),
        surfaceElevated: Color(hex: 0x3A3164),
        accent: Color(hex: 0xC4B5FD),
        accentSoft: Color(hex: 0xDDD6FE),
        starlight: Color(hex: 0xF5F3FF),
        textPrimary: Color(hex: 0xF8F5FF),
        textSecondary: Color(hex: 0xC7BFE6),
        stroke: Color(hex: 0x4C4278),
        operating: Color(hex: 0x7DD3FC),
        down: Color(hex: 0xF9A8D4),
        closed: Color(hex: 0xA5B4CF),
        refurbishment: Color(hex: 0xE9D5FF),
        waitShort: Color(hex: 0x67E8F9),
        waitMedium: Color(hex: 0xA78BFA),
        waitLong: Color(hex: 0xF472B6),
        favorite: Color(hex: 0xF5D0FE)
    )

    static let tomorrowland = CastleTheme(
        id: .tomorrowland,
        background: Color(hex: 0x071018),
        backgroundSecondary: Color(hex: 0x0C1B27),
        surface: Color(hex: 0x122433),
        surfaceElevated: Color(hex: 0x1A3346),
        accent: Color(hex: 0x22D3EE),
        accentSoft: Color(hex: 0x67E8F9),
        starlight: Color(hex: 0xE0F7FF),
        textPrimary: Color(hex: 0xF0FBFF),
        textSecondary: Color(hex: 0x93B4C7),
        stroke: Color(hex: 0x23485C),
        operating: Color(hex: 0x2DD4BF),
        down: Color(hex: 0xFB7185),
        closed: Color(hex: 0x7C93A3),
        refurbishment: Color(hex: 0xA5F3FC),
        waitShort: Color(hex: 0x22D3EE),
        waitMedium: Color(hex: 0x818CF8),
        waitLong: Color(hex: 0xE879F9),
        favorite: Color(hex: 0xA5F3FC)
    )

    static let hauntedMansion = CastleTheme(
        id: .hauntedMansion,
        background: Color(hex: 0x120814),
        backgroundSecondary: Color(hex: 0x1C0E22),
        surface: Color(hex: 0x27142E),
        surfaceElevated: Color(hex: 0x341C3C),
        accent: Color(hex: 0x34D399),
        accentSoft: Color(hex: 0x6EE7B7),
        starlight: Color(hex: 0xECFDF5),
        textPrimary: Color(hex: 0xF5F3FF),
        textSecondary: Color(hex: 0xC4B5D4),
        stroke: Color(hex: 0x4C2A58),
        operating: Color(hex: 0x34D399),
        down: Color(hex: 0xFB7185),
        closed: Color(hex: 0x9CA3AF),
        refurbishment: Color(hex: 0xC4B5FD),
        waitShort: Color(hex: 0x34D399),
        waitMedium: Color(hex: 0xA78BFA),
        waitLong: Color(hex: 0xF472B6),
        favorite: Color(hex: 0xA7F3D0)
    )

    static let mainStreetClassic = CastleTheme(
        id: .mainStreetClassic,
        background: Color(hex: 0x0B1A33),
        backgroundSecondary: Color(hex: 0x122544),
        surface: Color(hex: 0x1A3158),
        surfaceElevated: Color(hex: 0x23406C),
        accent: Color(hex: 0xE11D48),
        accentSoft: Color(hex: 0xFB7185),
        starlight: Color(hex: 0xFFF7ED),
        textPrimary: Color(hex: 0xFFF8F1),
        textSecondary: Color(hex: 0xD6CBBF),
        stroke: Color(hex: 0x3B547C),
        operating: Color(hex: 0x5EEAD4),
        down: Color(hex: 0xFDA4AF),
        closed: Color(hex: 0xB8C0D0),
        refurbishment: Color(hex: 0xFBCFE8),
        waitShort: Color(hex: 0x5EEAD4),
        waitMedium: Color(hex: 0x93C5FD),
        waitLong: Color(hex: 0xFB7185),
        favorite: Color(hex: 0xFECDD3)
    )
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = CastleTheme.castleNight
}

extension EnvironmentValues {
    var castleTheme: CastleTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}
