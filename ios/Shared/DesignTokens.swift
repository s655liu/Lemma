// DesignTokens.swift
// Chalk & Ledger Design System tokens for native iOS (SwiftUI + WidgetKit)
// Mirrors DESIGN.md: warm archival paper, deep carbon ink, signal vermilion accent, OLED keyguard stage.

import SwiftUI

enum ChalkPalette {
    // Paper & Carbon Surfaces
    static let surfaceCanvas = Color(hex: 0xF6F4EE)
    static let surfaceRecessed = Color(hex: 0xECE9E0)
    static let surfaceElevated = Color(hex: 0xFBF9F5)
    static let surfaceHover = Color(hex: 0xF1EEE6)

    // Ink
    static let inkPrimary = Color(hex: 0x141413)
    static let inkSecondary = Color(hex: 0x57534E)
    static let inkMuted = Color(hex: 0x78716C)

    // Hairlines
    static let borderSubtle = Color(hex: 0x141413).opacity(0.11)
    static let borderStrong = Color(hex: 0x141413).opacity(0.24)

    // One Bright Moment — Signal Vermilion
    static let accent = Color(hex: 0xD94E28)
    static let accentInk = Color(hex: 0xB83B1A)
    static let accentSoft = Color(hex: 0xD94E28).opacity(0.10)

    // Semantic Math States
    static let stateCorrect = Color(hex: 0x1E6B4B)
    static let stateCorrectBg = Color(hex: 0xE7F3ED)
    static let stateIncorrect = Color(hex: 0xB42318)
    static let stateIncorrectBg = Color(hex: 0xFCECEB)

    // Anodized OLED Keyguard Stage
    static let oledBezel = Color(hex: 0x1C1D20)
    static let oledScreen = Color(hex: 0x0B0C0E)
    static let oledWidget = Color(hex: 0x15171B)
    static let oledBorder = Color(hex: 0xF4F4F0).opacity(0.14)
    static let oledInk = Color(hex: 0xF4F4F0)
    static let oledMuted = Color(hex: 0x9E9FA6)
}

enum ChalkSpacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let base: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

enum ChalkFont {
    static func editorialTitle(_ size: CGFloat = 32) -> Font {
        .system(size: size, weight: .regular, design: .serif)
    }

    static func heading(_ size: CGFloat = 20) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }

    static func body(_ size: CGFloat = 15, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    static func mono(_ size: CGFloat = 13, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}

struct ChalkCardModifier: ViewModifier {
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(ChalkPalette.surfaceElevated)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(ChalkPalette.borderSubtle, lineWidth: 1)
            )
            .shadow(color: ChalkPalette.inkPrimary.opacity(0.05), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func chalkCard(padding: CGFloat = 18) -> some View {
        modifier(ChalkCardModifier(padding: padding))
    }
}
