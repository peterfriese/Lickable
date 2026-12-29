import SwiftUI

/// Dieter Rams / Braun meets Apple Voice Memos semantic styling.
/// All surfaces defer to system semantic grounds; instrument accents come from
/// WCAG AA/AAA-verified Asset Catalog `.colorset` tokens tuned for Light, Dark,
/// Elevated Dark (sheets), and High Contrast appearances.
enum TapeNoteStyle {
    /// Calibrated Nagra amber for chapter marker needles, pin tint, and VU caution zone.
    static let markerTint: Color = Color("MarkerAmber")

    /// Calibrated milled graphite / machined silver for optical rulers and waveform base.
    static let instrumentInk: Color = Color("InstrumentInk")

    /// Calibrated emerald green for nominal VU metering levels.
    static let acousticSafe: Color = Color("AcousticSafe")

    /// Concise, single-line friendly archive date format (e.g., "Dec 27") avoiding verbose
    /// orphan time wraps in list subtitles.
    static let shortDateFormat: Date.FormatStyle = .dateTime.month(.abbreviated).day()

    /// High-contrast foreground paired with solid or prominent AccentColor fills:
    /// white on Light `#B52217` (6.55:1 AA) and dark ground on Dark `#FF7D66` (8.37:1 AAA).
    static func onAccentForeground(for colorScheme: ColorScheme) -> Color {
        colorScheme == .dark ? Color(.systemBackground) : .white
    }

    /// Optical hairline rule with Increase Contrast parity.
    static func hairline(increasedContrast: Bool) -> Color {
        instrumentInk.opacity(increasedContrast ? 0.45 : 0.20)
    }

    /// Quiet recessed acoustic track window using semantic system fills.
    static func opticalTrackSurface(colorScheme: ColorScheme, increasedContrast: Bool) -> Color {
        if increasedContrast {
            return Color(.tertiarySystemFill).opacity(colorScheme == .dark ? 0.85 : 0.70)
        }
        return Color(.tertiarySystemFill).opacity(colorScheme == .dark ? 0.55 : 0.42)
    }

    /// Unplayed waveform bar fill with clear contrast across Light, Dark, and High Contrast.
    static func unplayedWaveform(
        isActive: Bool,
        increasedContrast: Bool,
        colorScheme: ColorScheme = .light
    ) -> Color {
        if increasedContrast {
            return instrumentInk.opacity(isActive ? 0.72 : 0.56)
        }
        if colorScheme == .dark {
            return instrumentInk.opacity(isActive ? 0.52 : 0.38)
        }
        return instrumentInk.opacity(isActive ? 0.44 : 0.30)
    }

    static func shortDate(_ date: Date) -> String {
        date.formatted(shortDateFormat)
    }
}

/// Restrained tactile press feedback for milled instrument buttons with Reduce Motion parity.
struct TactileInstrumentButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1.0)
            .opacity(configuration.isPressed ? 0.78 : 1.0)
            .animation(reduceMotion ? nil : .snappy(duration: 0.16), value: configuration.isPressed)
    }
}

/// Adaptive wrapping layout for tag chips so metadata adapts continuously across
/// compact iPhone, regular iPad widths, and AX3 Dynamic Type without clipping.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 6

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var maxLineWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            if currentX > 0 && currentX + size.width > maxWidth {
                maxLineWidth = max(maxLineWidth, currentX - spacing)
                currentX = 0
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }

        maxLineWidth = max(maxLineWidth, max(0, currentX - spacing))
        let totalHeight = subviews.isEmpty ? 0 : currentY + lineHeight
        return CGSize(
            width: proposal.width ?? maxLineWidth,
            height: totalHeight
        )
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(width: min(size.width, bounds.width), height: size.height)
            )
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

struct TagDisplayItem: Identifiable, Hashable {
    let id: String
    let label: String

    static func unique(from tags: [String]) -> [TagDisplayItem] {
        var seen: Set<String> = []
        var result: [TagDisplayItem] = []
        for raw in tags {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = trimmed.lowercased()
            guard !trimmed.isEmpty, seen.insert(key).inserted else { continue }
            result.append(TagDisplayItem(id: key, label: trimmed))
        }
        return result
    }
}

extension AcousticEnvironment {
    /// Quiet semantic tint backed by system and Asset Catalog contrast-verified colors.
    var semanticTint: Color {
        switch self {
        case .urban:
            return TapeNoteStyle.instrumentInk
        case .nature:
            return TapeNoteStyle.acousticSafe
        case .studio:
            return .accentColor
        case .conversation:
            return TapeNoteStyle.markerTint
        }
    }
}
