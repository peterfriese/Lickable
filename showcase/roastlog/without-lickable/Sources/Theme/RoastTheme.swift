import SwiftUI

enum RoastTheme {
    /// Warm specialty-coffee roasted copper accent
    static let accent = Color("AccentColor")

    /// Gold tone for star ratings
    static let starGold = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.98, green: 0.78, blue: 0.28, alpha: 1.0)
                : UIColor(red: 0.85, green: 0.59, blue: 0.10, alpha: 1.0)
        }
    )

    /// Subtle warm card surface for elevated hero elements inside scrollable content
    static let elevatedSurface = Color(.secondarySystemGroupedBackground)
    static let groupedBackground = Color(.systemGroupedBackground)

    /// Favorite crimson/terracotta tone
    static let favoriteRed = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.98, green: 0.42, blue: 0.39, alpha: 1.0)
                : UIColor(red: 0.82, green: 0.23, blue: 0.22, alpha: 1.0)
        }
    )

    /// Adaptive accent colors per brew method
    static func color(for method: BrewMethod) -> Color {
        switch method {
        case .v60:
            return Color(
                uiColor: UIColor { traits in
                    traits.userInterfaceStyle == .dark
                        ? UIColor(red: 0.91, green: 0.56, blue: 0.34, alpha: 1.0)
                        : UIColor(red: 0.74, green: 0.36, blue: 0.16, alpha: 1.0)
                }
            )
        case .chemex:
            return Color(
                uiColor: UIColor { traits in
                    traits.userInterfaceStyle == .dark
                        ? UIColor(red: 0.38, green: 0.77, blue: 0.70, alpha: 1.0)
                        : UIColor(red: 0.14, green: 0.50, blue: 0.46, alpha: 1.0)
                }
            )
        case .aeroPress:
            return Color(
                uiColor: UIColor { traits in
                    traits.userInterfaceStyle == .dark
                        ? UIColor(red: 0.55, green: 0.67, blue: 0.96, alpha: 1.0)
                        : UIColor(red: 0.25, green: 0.39, blue: 0.72, alpha: 1.0)
                }
            )
        case .espresso:
            return Color(
                uiColor: UIColor { traits in
                    traits.userInterfaceStyle == .dark
                        ? UIColor(red: 0.84, green: 0.58, blue: 0.46, alpha: 1.0)
                        : UIColor(red: 0.49, green: 0.29, blue: 0.20, alpha: 1.0)
                }
            )
        }
    }
}

enum BrewFormatting {
    static func grams(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))g"
        }
        return String(format: "%.1fg", value)
    }

    static func ratio(dose: Double, yield: Double) -> String {
        guard dose > 0, yield > 0 else { return "—" }
        let factor = yield / dose
        return String(format: "1:%.1f", factor)
    }

    static func duration(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let minutes = clamped / 60
        let seconds = clamped % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    static func duration(_ totalSeconds: Double) -> String {
        duration(Int(totalSeconds.rounded(.down)))
    }
}
