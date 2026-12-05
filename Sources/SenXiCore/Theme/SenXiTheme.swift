import AppKit
import SwiftUI

public enum TimePhase: String, CaseIterable, Sendable {
    case dawn   // 05:30 - 09:00 晨露青岚
    case day    // 09:00 - 16:30 宣纸墨绿
    case dusk   // 16:30 - 19:00 晚霞暖宣
    case night  // 19:00 - 05:30 深松夜色

    public static func current(for date: Date = Date()) -> TimePhase {
        let cal = Calendar.current
        let hour = Double(cal.component(.hour, from: date)) + Double(cal.component(.minute, from: date)) / 60.0
        if hour >= 5.5 && hour < 9.0 { return .dawn }
        if hour >= 9.0 && hour < 16.5 { return .day }
        if hour >= 16.5 && hour < 19.0 { return .dusk }
        return .night
    }

    public var label: String {
        switch self {
        case .dawn: return "晨露青岚"
        case .day: return "宣纸墨绿"
        case .dusk: return "晚霞暖宣"
        case .night: return "深松夜色"
        }
    }
}

/// Complete resolved color palette for the Popover and Cards across all 4 time phases.
public struct ThemePalette: Sendable {
    public let phase: TimePhase
    public let isDark: Bool
    public let label: String

    public let canvas: Color
    public let card: Color
    public let cardSubtle: Color
    public let accentDeep: Color
    public let accentMid: Color
    public let accentTint: Color
    public let emblemA: Color
    public let emblemB: Color
    public let gilt: Color
    public let giltTint: Color
    public let inkPrimary: Color
    public let inkSecondary: Color
    public let inkTertiary: Color
    public let border: Color
    public let borderStrong: Color
    public let cardShadow: Color
    public let amberAccent: Color
    public let amberTint: Color

    public static func resolve(mode: ThemeMode, date: Date = Date()) -> ThemePalette {
        switch mode {
        case .light:
            return .day
        case .dark:
            return .night
        case .auto:
            switch TimePhase.current(for: date) {
            case .dawn: return .dawn
            case .day: return .day
            case .dusk: return .dusk
            case .night: return .night
            }
        }
    }

    public static let day = ThemePalette(
        phase: .day,
        isDark: false,
        label: "宣纸墨绿",
        canvas: Color(hex: 0xF3F5F2),
        card: .white,
        cardSubtle: Color(hex: 0xEBF0EC),
        accentDeep: Color(hex: 0x1B4332),
        accentMid: Color(hex: 0x2D6A4F),
        accentTint: Color(hex: 0xE5EFE9),
        emblemA: Color(hex: 0x1B4332),
        emblemB: Color(hex: 0x2D6A4F),
        gilt: Color(hex: 0x9E7B3B),
        giltTint: Color(hex: 0xF7F1E3),
        inkPrimary: Color(hex: 0x13231C),
        inkSecondary: Color(hex: 0x52665D),
        inkTertiary: Color(hex: 0x83948C),
        border: Color(hex: 0x1B4332).opacity(0.10),
        borderStrong: Color(hex: 0x1B4332).opacity(0.24),
        cardShadow: Color(hex: 0x13231C).opacity(0.05),
        amberAccent: Color(hex: 0xB77914),
        amberTint: Color(hex: 0xFDF5E6)
    )

    public static let dawn = ThemePalette(
        phase: .dawn,
        isDark: false,
        label: "晨露青岚",
        canvas: Color(hex: 0xE4F0F1),
        card: Color(hex: 0xF5FBFC),
        cardSubtle: Color(hex: 0xD5E8EA),
        accentDeep: Color(hex: 0x12545A),
        accentMid: Color(hex: 0x237A82),
        accentTint: Color(hex: 0xCEE5E8),
        emblemA: Color(hex: 0x12545A),
        emblemB: Color(hex: 0x2A8A92),
        gilt: Color(hex: 0x2A7078),
        giltTint: Color(hex: 0xD7ECEE),
        inkPrimary: Color(hex: 0x0F272A),
        inkSecondary: Color(hex: 0x41656A),
        inkTertiary: Color(hex: 0x719196),
        border: Color(hex: 0x12545A).opacity(0.12),
        borderStrong: Color(hex: 0x12545A).opacity(0.28),
        cardShadow: Color(hex: 0x0F272A).opacity(0.06),
        amberAccent: Color(hex: 0xB77914),
        amberTint: Color(hex: 0xFDF5E6)
    )

    public static let dusk = ThemePalette(
        phase: .dusk,
        isDark: false,
        label: "晚霞暖宣",
        canvas: Color(hex: 0xF3E6D8),
        card: Color(hex: 0xFCF7F0),
        cardSubtle: Color(hex: 0xEBDBC9),
        accentDeep: Color(hex: 0x8C4A27),
        accentMid: Color(hex: 0xB46336),
        accentTint: Color(hex: 0xEEDAC6),
        emblemA: Color(hex: 0x8C4A27),
        emblemB: Color(hex: 0xC47444),
        gilt: Color(hex: 0x9C522B),
        giltTint: Color(hex: 0xF2DEC8),
        inkPrimary: Color(hex: 0x2B1D14),
        inkSecondary: Color(hex: 0x6D5242),
        inkTertiary: Color(hex: 0x9A7E6D),
        border: Color(hex: 0x8C4A27).opacity(0.13),
        borderStrong: Color(hex: 0x8C4A27).opacity(0.28),
        cardShadow: Color(hex: 0x2B1D14).opacity(0.06),
        amberAccent: Color(hex: 0xA83E17),
        amberTint: Color(hex: 0xFCE9DD)
    )

    public static let night = ThemePalette(
        phase: .night,
        isDark: true,
        label: "深松夜色",
        canvas: Color(hex: 0x111D18),
        card: Color(hex: 0x182822),
        cardSubtle: Color(hex: 0x21352D),
        accentDeep: Color(hex: 0x78C6A3),
        accentMid: Color(hex: 0x57A782),
        accentTint: Color(hex: 0x78C6A3).opacity(0.15),
        emblemA: Color(hex: 0x235943),
        emblemB: Color(hex: 0x3E8A68),
        gilt: Color(hex: 0xE0BD74),
        giltTint: Color(hex: 0xE0BD74).opacity(0.14),
        inkPrimary: Color(hex: 0xEDF3EF),
        inkSecondary: Color(hex: 0xA6BBB0),
        inkTertiary: Color(hex: 0x6D8378),
        border: Color(hex: 0xD7F0E2).opacity(0.10),
        borderStrong: Color(hex: 0x78C6A3).opacity(0.32),
        cardShadow: Color.black.opacity(0.28),
        amberAccent: Color(hex: 0xE9B454),
        amberTint: Color(hex: 0xE9B454).opacity(0.14)
    )
}

public enum SenXiTheme {
    public static func color(for level: USLevel) -> Color {
        switch level {
        case .good: return Color(hex: 0x2A8C61)
        case .moderate: return Color(hex: 0xC9971A)
        case .sensitive: return Color(hex: 0xD9722B)
        case .unhealthy: return Color(hex: 0xC94444)
        case .veryUnhealthy: return Color(hex: 0x7E4B9E)
        case .hazardous: return Color(hex: 0x6B213A)
        }
    }

    public static func nsColor(for level: USLevel) -> NSColor {
        switch level {
        case .good: return NSColor(hex: 0x2A8C61)
        case .moderate: return NSColor(hex: 0xC9971A)
        case .sensitive: return NSColor(hex: 0xD9722B)
        case .unhealthy: return NSColor(hex: 0xC94444)
        case .veryUnhealthy: return NSColor(hex: 0x7E4B9E)
        case .hazardous: return NSColor(hex: 0x6B213A)
        }
    }

    public static func softBackground(for level: USLevel) -> Color {
        color(for: level).opacity(0.13)
    }

    public static func skyColors(for mode: AtmosphereMode) -> [Color] {
        switch mode {
        case .sunny: return [Color(hex: 0xDCEEF6), Color(hex: 0xF7F3E7)]
        case .fewClouds: return [Color(hex: 0xD6E8EF), Color(hex: 0xEEF4F1)]
        case .cloudy: return [Color(hex: 0xCAD9DF), Color(hex: 0xE7ECEA)]
        case .overcast: return [Color(hex: 0x9BAEB6), Color(hex: 0xCDD7DA)]
        case .lightRain: return [Color(hex: 0x4E6B77), Color(hex: 0x7D9AA3)]
        case .heavyRain: return [Color(hex: 0x2D4450), Color(hex: 0x516E7A)]
        case .thunderstorm: return [Color(hex: 0x1E2D3D), Color(hex: 0x3F5368)]
        case .lightSnow: return [Color(hex: 0x7D98A8), Color(hex: 0xB9CCD6)]
        case .heavySnow: return [Color(hex: 0x5B7789), Color(hex: 0x9AB2C0)]
        case .fog: return [Color(hex: 0xB9C9C4), Color(hex: 0xE2EAE7)]
        case .haze: return [Color(hex: 0xC9BC9F), Color(hex: 0xEAE2D0)]
        case .clearNight: return [Color(hex: 0x0D1E2B), Color(hex: 0x1E3A47)]
        case .windy: return [Color(hex: 0xCBE4E2), Color(hex: 0xECF4F1)]
        }
    }

    /// Piecewise-linear normalized position (0...1) across the 6 equal US AQI segments.
    public static func spectrumPosition(for aqi: Int) -> Double {
        let clamped = max(0.0, min(500.0, Double(aqi)))
        let seg = 1.0 / 6.0
        switch clamped {
        case 0...50: return (clamped / 50.0) * seg
        case 50...100: return seg + ((clamped - 50.0) / 50.0) * seg
        case 100...150: return 2 * seg + ((clamped - 100.0) / 50.0) * seg
        case 150...200: return 3 * seg + ((clamped - 150.0) / 50.0) * seg
        case 200...300: return 4 * seg + ((clamped - 200.0) / 100.0) * seg
        default: return 5 * seg + ((clamped - 300.0) / 200.0) * seg
        }
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

public extension NSColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(srgbRed: r, green: g, blue: b, alpha: alpha)
    }
}
