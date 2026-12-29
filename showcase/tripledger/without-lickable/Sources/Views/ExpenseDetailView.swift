import SwiftUI

struct ExpenseDetailView: View {
    @Environment(TripStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let expenseID: UUID

    @State private var isShowingDeleteConfirmation = false

    var body: some View {
        if let expense = store.expense(for: expenseID) {
            let payer = store.traveler(for: expense.payerID)

            List {
                receiptHeaderSection(expense: expense, payer: payer)

                if !expense.notes.isEmpty {
                    Section("Notes") {
                        Text(expense.notes)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .padding(.vertical, 2)
                    }
                }

                splitBreakdownSection(expense: expense)

                Section {
                    Button(role: .destructive) {
                        isShowingDeleteConfirmation = true
                    } label: {
                        HStack(spacing: 6) {
                            Spacer()
                            Image(systemName: "trash")
                            Text("Delete Expense")
                            Spacer()
                        }
                        .font(.body.weight(.semibold))
                    }
                    .accessibilityIdentifier("detailDeleteExpenseButton")
                }
            }
            .listStyle(.insetGrouped)
            .toolbar(.hidden, for: .tabBar)
            .navigationTitle("Expense Details")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(
                "Delete \"\(expense.title)\"?",
                isPresented: $isShowingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Expense", role: .destructive) {
                    store.deleteExpense(id: expense.id)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Balances will recalculate immediately. You can undo this right after deleting.")
            }
        } else {
            ContentUnavailableView(
                "Expense Removed",
                systemImage: "receipt",
                description: Text("This expense is no longer in the trip ledger.")
            )
        }
    }

    private func receiptHeaderSection(expense: Expense, payer: Traveler) -> some View {
        Section {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    CategoryIconBadge(category: expense.category, size: 56)

                    Text(expense.title)
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)

                    Text(CurrencyFormatter.formatEUR(cents: expense.amountCents))
                        .font(.system(size: 36, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.primary)

                    HStack(spacing: 8) {
                        HStack(spacing: 5) {
                            Image(systemName: expense.category.systemImage)
                            Text(expense.category.title)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(TripTheme.categoryColor(expense.category))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            TripTheme.categoryColor(expense.category).opacity(0.14),
                            in: Capsule()
                        )

                        Text(expense.splitSummaryText)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.secondary.opacity(0.12), in: Capsule())
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 4)

                Divider()

                VStack(spacing: 10) {
                    HStack {
                        Text("Paid by")
                            .foregroundStyle(.secondary)
                        Spacer()
                        HStack(spacing: 8) {
                            TravelerAvatar(traveler: payer, size: 24)
                            Text(payer.isCurrentUser ? "\(payer.name) (You)" : payer.name)
                                .font(.body.weight(.semibold))
                        }
                    }

                    HStack {
                        Text("Date")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(expense.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day().year()))
                            .font(.body)
                    }

                    HStack {
                        Text("Split Method")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(expense.splitMode.title)
                            .font(.body)
                    }
                }
                .font(.subheadline)
            }
            .padding(.vertical, 6)
        }
    }

    private func splitBreakdownSection(expense: Expense) -> some View {
        Section {
            ForEach(store.travelers) { traveler in
                let share = expense.shareCents(for: traveler.id)
                let paid = expense.payerID == traveler.id ? expense.amountCents : 0
                let netImpact = paid - share
                let percentage = expense.amountCents > 0
                    ? (Double(share) / Double(expense.amountCents)) * 100.0
                    : 0.0

                if share > 0 || paid > 0 {
                    HStack(spacing: 12) {
                        TravelerAvatar(traveler: traveler, size: 34)

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(traveler.isCurrentUser ? "\(traveler.name) (You)" : traveler.name)
                                    .font(.body.weight(.semibold))

                                if paid > 0 {
                                    Text("Payer")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(TripTheme.brandAccent)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(TripTheme.brandAccent.opacity(0.14), in: Capsule())
                                }
                            }

                            Text(String(format: "%.1f%% of total", percentage))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 2) {
                            Text(CurrencyFormatter.formatEUR(cents: share))
                                .font(.body.weight(.semibold).monospacedDigit())

                            if netImpact != 0 {
                                Text(
                                    netImpact > 0
                                        ? "Lent \(CurrencyFormatter.formatEUR(cents: netImpact))"
                                        : "Owes \(CurrencyFormatter.formatEUR(cents: -netImpact))"
                                )
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(TripTheme.balanceColor(for: netImpact))
                            } else {
                                Text("Even")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        } header: {
            Text("Itemized Split Breakdown")
        } footer: {
            let sum = expense.splits.reduce(0) { $0 + $1.amountCents }
            Text("Splits sum to \(CurrencyFormatter.formatEUR(cents: sum)) across \(expense.participantCount) \(expense.participantCount == 1 ? "traveler" : "travelers").")
        }
    }
}
