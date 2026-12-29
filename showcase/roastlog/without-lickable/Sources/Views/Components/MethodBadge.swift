import SwiftUI

struct MethodBadge: View {
    let method: BrewMethod
    var compact: Bool = false

    private var tint: Color {
        RoastTheme.color(for: method)
    }

    var body: some View {
        HStack(spacing: compact ? 4 : 5) {
            Image(systemName: method.symbolName)
                .font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
            Text(method.rawValue)
                .font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, compact ? 8 : 10)
        .padding(.vertical, compact ? 4 : 5)
        .background(tint.opacity(0.14), in: Capsule())
    }
}
