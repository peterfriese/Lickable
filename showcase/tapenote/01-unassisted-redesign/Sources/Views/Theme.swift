import SwiftUI
import UIKit

enum TapeNoteTheme {
    // MARK: - Signature Hardware Accents

    /// Nagra-inspired anodized vermilion for record trigger, active playhead, and primary focus.
    static let vermilion = Color("AccentColor")

    /// Warm brass/amber for chapter markers and pinned recordings.
    static let amber = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.96, green: 0.70, blue: 0.28, alpha: 1.0)
            : UIColor(red: 0.78, green: 0.49, blue: 0.08, alpha: 1.0)
    })

    // MARK: - Precision Metering Tones

    static let meterNominal = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.25, green: 0.78, blue: 0.48, alpha: 1.0)
            : UIColor(red: 0.18, green: 0.65, blue: 0.39, alpha: 1.0)
    })

    static let meterCaution = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.96, green: 0.74, blue: 0.24, alpha: 1.0)
            : UIColor(red: 0.85, green: 0.58, blue: 0.10, alpha: 1.0)
    })

    // MARK: - Semantic Surfaces

    static let canvas = Color(.systemGroupedBackground)
    static let surface = Color(.secondarySystemGroupedBackground)
    static let subtleFill = Color(.tertiarySystemFill)
    static let hairline = Color(.separator)

    /// Precision dark anodized aluminum surface for live acoustic metering.
    static let meterFaceplate = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.07, green: 0.07, blue: 0.08, alpha: 1.0)
            : UIColor(red: 0.10, green: 0.10, blue: 0.11, alpha: 1.0)
    })

    // MARK: - Editorial Helpers

    static func formatLibraryDuration(_ totalSeconds: TimeInterval) -> String {
        let totalMinutes = max(0, Int((totalSeconds / 60.0).rounded()))
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 {
            return "\(hours) hr \(minutes) min"
        }
        return "\(minutes) min"
    }

    static func formatSampleRate(_ hz: Int) -> String {
        if hz >= 1000 && hz.isMultiple(of: 1000) {
            return "\(hz / 1000) kHz"
        }
        return String(format: "%.1f kHz", Double(hz) / 1000.0)
    }

    static func formatRemaining(_ current: TimeInterval, total: TimeInterval) -> String {
        let remaining = max(0, total - current)
        return "-\(TimecodeFormatter.formatPrecise(remaining))"
    }
}

extension AcousticEnvironment {
    /// Restrained, adaptive studio-ink color used subtly for iconography and tiny accents.
    var inkColor: Color {
        switch self {
        case .urban:
            return Color(uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(red: 0.45, green: 0.67, blue: 0.88, alpha: 1.0)
                    : UIColor(red: 0.22, green: 0.41, blue: 0.60, alpha: 1.0)
            })
        case .nature:
            return Color(uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(red: 0.38, green: 0.78, blue: 0.56, alpha: 1.0)
                    : UIColor(red: 0.17, green: 0.50, blue: 0.34, alpha: 1.0)
            })
        case .studio:
            return Color(uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(red: 0.90, green: 0.61, blue: 0.34, alpha: 1.0)
                    : UIColor(red: 0.65, green: 0.37, blue: 0.14, alpha: 1.0)
            })
        case .conversation:
            return Color(uiColor: UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(red: 0.71, green: 0.58, blue: 0.88, alpha: 1.0)
                    : UIColor(red: 0.43, green: 0.30, blue: 0.58, alpha: 1.0)
            })
        }
    }
}
