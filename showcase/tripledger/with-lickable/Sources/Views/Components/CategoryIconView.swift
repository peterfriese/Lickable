import SwiftUI

struct CategoryIconView: View {
    let category: ExpenseCategory
    var prominent: Bool = false

    @ScaledMetric(relativeTo: .body) private var regularSize: CGFloat = 38
    @ScaledMetric(relativeTo: .title3) private var prominentSize: CGFloat = 48

    var body: some View {
        let dimension = prominent ? prominentSize : regularSize
        Image(systemName: category.systemImage)
            .font(prominent ? .title3 : .body)
            .fontWeight(.medium)
            .symbolRenderingMode(.hierarchical)
            .foregroundStyle(category.tintColor)
            .frame(width: dimension, height: dimension)
            .background(
                category.tintColor.opacity(0.14),
                in: RoundedRectangle(cornerRadius: prominent ? 12 : 10, style: .continuous)
            )
            .accessibilityHidden(true)
    }
}
