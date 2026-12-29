import SwiftUI

enum TapeNotePalette {
    static let heroGradient = LinearGradient(
        colors: [
            Color(red: 0.24, green: 0.12, blue: 0.85),
            Color(red: 0.56, green: 0.14, blue: 0.90),
            Color(red: 0.92, green: 0.16, blue: 0.56)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let recordButtonGradient = LinearGradient(
        colors: [
            Color(red: 1.0, green: 0.22, blue: 0.34),
            Color(red: 0.88, green: 0.06, blue: 0.24)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let primaryActionGradient = LinearGradient(
        colors: [
            Color(red: 0.33, green: 0.20, blue: 0.95),
            Color(red: 0.88, green: 0.16, blue: 0.58)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let canvasBackground = LinearGradient(
        colors: [
            Color(red: 0.96, green: 0.95, blue: 1.0),
            Color(red: 0.99, green: 0.95, blue: 0.98)
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    static let tagColors: [Color] = [
        Color(red: 0.36, green: 0.24, blue: 0.94),
        Color(red: 0.88, green: 0.17, blue: 0.54),
        Color(red: 0.06, green: 0.62, blue: 0.56),
        Color(red: 0.92, green: 0.45, blue: 0.10),
        Color(red: 0.14, green: 0.48, blue: 0.92),
        Color(red: 0.62, green: 0.20, blue: 0.86)
    ]

    static func tagColor(for tag: String) -> Color {
        let hash = abs(tag.lowercased().unicodeScalars.reduce(0) { $0 &* 31 &+ Int($1.value) })
        return tagColors[hash % tagColors.count]
    }
}

extension AcousticEnvironment {
    var primaryColor: Color {
        switch self {
        case .urban:
            return Color(red: 0.35, green: 0.28, blue: 0.96)
        case .nature:
            return Color(red: 0.08, green: 0.68, blue: 0.48)
        case .studio:
            return Color(red: 0.88, green: 0.18, blue: 0.56)
        case .conversation:
            return Color(red: 0.95, green: 0.46, blue: 0.14)
        }
    }

    var secondaryColor: Color {
        switch self {
        case .urban:
            return Color(red: 0.12, green: 0.64, blue: 0.96)
        case .nature:
            return Color(red: 0.22, green: 0.78, blue: 0.30)
        case .studio:
            return Color(red: 0.52, green: 0.18, blue: 0.92)
        case .conversation:
            return Color(red: 0.94, green: 0.22, blue: 0.44)
        }
    }

    var badgeGradient: LinearGradient {
        LinearGradient(
            colors: [primaryColor, secondaryColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var cardTintGradient: LinearGradient {
        LinearGradient(
            colors: [
                primaryColor.opacity(0.14),
                secondaryColor.opacity(0.08),
                Color.white.opacity(0.92)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
