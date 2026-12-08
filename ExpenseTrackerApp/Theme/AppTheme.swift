import SwiftUI

public struct AppThemePalette {
    public let background: Color
    public let cardSurface: Color
    public let darkCardSurface: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let darkCardTextPrimary: Color
    public let darkCardTextSecondary: Color
    public let iconBackground: Color
    public let darkCardIconBackground: Color
    public let chartLine: Color
    public let bottomNavBackground: Color
    public let bottomNavSelectedBackground: Color
    public let isDark: Bool

    public static let primaryAccent = Color(hex: "#EA3B35")
    public static let incomeGreen = Color(hex: "#4CAF50")
    public static let expenseRed = Color(hex: "#EA3B35")

    public static let light = AppThemePalette(
        background: Color(hex: "#F3F3F1"),
        cardSurface: Color(hex: "#E5E5E2"),
        darkCardSurface: Color(hex: "#020203"),
        textPrimary: Color(hex: "#020203"),
        textSecondary: Color(hex: "#767677"),
        darkCardTextPrimary: Color(hex: "#F3F3F1"),
        darkCardTextSecondary: Color(hex: "#A1A1A4"),
        iconBackground: Color(hex: "#E5E5E2"),
        darkCardIconBackground: Color(hex: "#2E2E33"),
        chartLine: Color(hex: "#020203"),
        bottomNavBackground: Color(hex: "#E5E5E2"),
        bottomNavSelectedBackground: Color(hex: "#F3F3F1"),
        isDark: false
    )

    public static let dark = AppThemePalette(
        background: Color(hex: "#0C0C0E"),
        cardSurface: Color(hex: "#18181B"),
        darkCardSurface: Color(hex: "#242428"),
        textPrimary: Color(hex: "#FFFFFF"),
        textSecondary: Color(hex: "#A1A1A4"),
        darkCardTextPrimary: Color(hex: "#FFFFFF"),
        darkCardTextSecondary: Color(hex: "#C7C7CC"),
        iconBackground: Color(hex: "#242428"),
        darkCardIconBackground: Color(hex: "#323238"),
        chartLine: Color(hex: "#FFFFFF"),
        bottomNavBackground: Color(hex: "#242428"),
        bottomNavSelectedBackground: Color(hex: "#0C0C0E"),
        isDark: true
    )
}

private struct AppPaletteKey: EnvironmentKey {
    static let defaultValue: AppThemePalette = .light
}

public extension EnvironmentValues {
    var appPalette: AppThemePalette {
        get { self[AppPaletteKey.self] }
        set { self[AppPaletteKey.self] = newValue }
    }
}

public extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 234, 59, 53)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}

public struct GlassBox<Content: View>: View {
    @Environment(\.appPalette) private var palette
    let cornerRadius: CGFloat
    let content: () -> Content

    public init(cornerRadius: CGFloat = 24, @ViewBuilder content: @escaping () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content
    }

    public var body: some View {
        let bgColors: [Color] = palette.isDark
            ? [Color(hex: "#18181B").opacity(0.95), Color(hex: "#0C0C0E").opacity(0.90)]
            : [Color(hex: "#E5E5E2").opacity(0.95), Color(hex: "#E5E5E2").opacity(0.80)]

        let borderColors: [Color] = palette.isDark
            ? [Color.white.opacity(0.20), Color.white.opacity(0.05)]
            : [Color(hex: "#020203").opacity(0.10), Color(hex: "#020203").opacity(0.02)]

        content()
            .background(
                LinearGradient(colors: bgColors, startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(colors: borderColors, startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1
                    )
            )
    }
}
