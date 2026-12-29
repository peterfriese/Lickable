import SwiftUI

struct ExpenseRowView: View {
    let expense: Expense
    let payer: Traveler

    var body: some View {
        HStack(spacing: 12) {
            CategoryIconBadge(category: expense.category, size: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Text("Paid by \(payer.name) · \(expense.splitSummaryText)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .layoutPriority(1)

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 3) {
                Text(CurrencyFormatter.formatEUR(cents: expense.amountCents))
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: true, vertical: false)

                Text(expense.date.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(expense.title), \(expense.category.title), \(CurrencyFormatter.formatEUR(cents: expense.amountCents)), paid by \(payer.name), \(expense.splitSummaryText), \(expense.date.formatted(.dateTime.month(.abbreviated).day()))"
        )
    }
}
