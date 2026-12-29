import SwiftUI

struct ExpenseDetailView: View {
    @Environment(TripStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let expenseID: Expense.ID

    @State private var isConfirmingDelete: Bool = false

    private var expense: Expense? {
        store.expense(for: expenseID)
    }

    var body: some View {
        if let expense {
            let payer = store.traveler(for: expense.payerID)
            let itemizedShares = expense.itemizedSharesCents(orderedBy: store.travelers)

            List {
                Section {
                    HStack(alignment: .top, spacing: 14) {
                        CategoryIconView(category: expense.category, prominent: true)

                        VStack(alignment: .leading, spacing: 6) {
                            Text(expense.title)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.primary)

                            Text(CurrencyFormatting.formatEUR(cents: expense.amountCents))
                                .font(.largeTitle.bold())
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                                .contentTransition(.numericText())
                        }
                    }
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine)

                    LabeledContent("Category") {
                        Label(expense.category.title, systemImage: expense.category.systemImage)
                            .foregroundStyle(.primary)
                    }

                    LabeledContent("Paid By", value: payer.displayNameWithYou)
                    LabeledContent("Date", value: CurrencyFormatting.formatFullDate(expense.date))
                    LabeledContent("Split", value: expense.shareSummary(travelerCount: store.travelers.count))
                }

                if !expense.notes.isEmpty {
                    Section("Notes") {
                        Text(expense.notes)
                            .font(.body)
                            .foregroundStyle(.primary)
                    }
                }

                Section {
                    ForEach(itemizedShares, id: \.traveler.id) { entry in
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.traveler.displayNameWithYou)
                                    .font(.body)
                                    .foregroundStyle(.primary)

                                if entry.traveler.id == expense.payerID {
                                    Text("Paid full bill")
                                        .font(.footnote)
                                        .foregroundStyle(Color("BalancePositive"))
                                }
                            }

                            Spacer()

                            Text(CurrencyFormatting.formatEUR(cents: entry.cents))
                                .font(.body.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    Text("Itemized Split")
                } footer: {
                    Text("All shares sum to \(CurrencyFormatting.formatEUR(cents: expense.amountCents)).")
                }

                Section {
                    Button("Delete Expense", role: .destructive) {
                        isConfirmingDelete = true
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Expense")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                "Delete Expense?",
                isPresented: $isConfirmingDelete,
                titleVisibility: .visible
            ) {
                Button("Delete Expense", role: .destructive) {
                    withAnimation(reduceMotion ? nil : .snappy) {
                        store.deleteExpense(id: expense.id, undoManager: undoManager)
                    }
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("\"\(expense.title)\" (\(CurrencyFormatting.formatEUR(cents: expense.amountCents))) will be removed and balances recalculated.")
            }
        } else {
            ContentUnavailableView(
                "Expense Removed",
                systemImage: "trash",
                description: Text("This expense is no longer part of the trip.")
            )
            .navigationTitle("Expense")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
