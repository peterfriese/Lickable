import SwiftUI

/// Custom SwiftUI Layout that positions a full-width track, a zero-centered proportional bar,
/// and a center tick mark without using GeometryReader.
private struct DivergingBarLayout: Layout {
    /// Value in [-1.0, 1.0]. Positive extends right from center; negative extends left from center.
    var ratio: Double

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 160
        let height = proposal.height ?? 8
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }

        // 0: Background track
        subviews[0].place(
            at: CGPoint(x: bounds.minX, y: bounds.minY),
            proposal: ProposedViewSize(width: bounds.width, height: bounds.height)
        )

        // 1: Proportional diverging fill
        let clamped = max(-1.0, min(1.0, ratio))
        let halfWidth = bounds.width / 2
        let rawFillWidth = abs(clamped) * halfWidth
        let fillWidth: CGFloat
        if abs(clamped) < 0.001 {
            fillWidth = 0
        } else {
            fillWidth = max(min(rawFillWidth, halfWidth), min(6, halfWidth))
        }

        let fillX = clamped >= 0 ? bounds.midX : bounds.midX - fillWidth
        subviews[1].place(
            at: CGPoint(x: fillX, y: bounds.minY),
            proposal: ProposedViewSize(width: fillWidth, height: bounds.height)
        )

        // 2: Center zero tick
        let tickWidth: CGFloat = 2
        subviews[2].place(
            at: CGPoint(x: bounds.midX - tickWidth / 2, y: bounds.minY - 1),
            proposal: ProposedViewSize(width: tickWidth, height: bounds.height + 2)
        )
    }
}

/// Signature Moment #1: Proportional zero-centered balance bar showing who is owed vs. who owes.
struct ProportionalBalanceBar: View {
    let netCents: Int
    let maxAbsoluteCents: Int
    var compact: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .caption) private var standardHeight: CGFloat = 8
    @ScaledMetric(relativeTo: .caption) private var compactHeight: CGFloat = 6

    private var ratio: Double {
        guard maxAbsoluteCents > 0, netCents != 0 else { return 0 }
        return Double(netCents) / Double(maxAbsoluteCents)
    }

    private var fillColor: Color {
        if netCents > 0 {
            Color("BalancePositive")
        } else if netCents < 0 {
            Color("BalanceNegative")
        } else {
            Color("BalanceNeutral")
        }
    }

    var body: some View {
        let barHeight = compact ? compactHeight : standardHeight
        DivergingBarLayout(ratio: ratio) {
            Capsule()
                .fill(Color(.tertiarySystemFill))

            Capsule()
                .fill(fillColor)

            Capsule()
                .fill(Color(.separator))
        }
        .frame(height: barHeight)
        .animation(reduceMotion ? nil : .snappy(duration: 0.32), value: ratio)
        .accessibilityHidden(true)
    }
}
