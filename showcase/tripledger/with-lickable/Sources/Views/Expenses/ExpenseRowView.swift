import SwiftUI

struct ExpenseRowView: View {
    let expense: Expense
    let payer: Traveler
    let travelerCount: Int
    var showDate: Bool = false
    var showNotePreview: Bool = false

    private var accessibilitySummary: String {
        let amount = CurrencyFormatting.formatEUR(cents: expense.amountCents)
        let date = CurrencyFormatting.formatShortDate(expense.date)
        return "\(expense.title), \(expense.category.title), \(amount), paid by \(payer.name), \(expense.shareSummary(travelerCount: travelerCount)), \(date)"
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            CategoryIconView(category: expense.category)

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text("Paid by \(payer.name) · \(expense.shareSummary(travelerCount: travelerCount))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if showNotePreview, !expense.notes.isEmpty {
                    Text(expense.notes)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 3) {
                Text(CurrencyFormatting.formatEUR(cents: expense.amountCents))
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())

                if showDate {
                    Text(CurrencyFormatting.formatShortDate(expense.date))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }
}
