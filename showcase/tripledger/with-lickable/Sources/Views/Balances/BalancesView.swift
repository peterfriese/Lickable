import SwiftUI

struct BalancesView: View {
    @Environment(TripStore.self) private var store
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var activeSettlementDraft: SettlementDraft?
    @State private var settlementPendingDeletion: Settlement?

    private var sortedBalances: [TravelerBalance] {
        store.sortedBalancesForDisplay
    }

    private var suggestedSettlements: [SuggestedSettlement] {
        store.suggestedSettlements
    }

    var body: some View {
        List {
            Section {
                ForEach(sortedBalances) { balance in
                    TravelerBalanceRow(
                        balance: balance,
                        maxAbsoluteNetCents: store.maxAbsoluteNetCents
                    )
                }
            } header: {
                Text("Traveler Balances")
            } footer: {
                Text("Total trip spend is \(CurrencyFormatting.formatEUR(cents: store.totalSpendCents)) across \(store.travelers.count) travelers.")
            }

            Section {
                if suggestedSettlements.isEmpty {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(Color("BalancePositive"))
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Everyone is settled up")
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text("All trip balances are at €0.00.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine)
                } else {
                    ForEach(suggestedSettlements) { suggestion in
                        SuggestedSettlementRow(
                            suggestion: suggestion,
                            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize
                        ) {
                            activeSettlementDraft = SettlementDraft(
                                fromTravelerID: suggestion.from.id,
                                toTravelerID: suggestion.to.id,
                                amountCents: suggestion.amountCents
                            )
                        }
                    }
                }
            } header: {
                Text("Simplified Settlements")
            } footer: {
                if !suggestedSettlements.isEmpty {
                    let count = suggestedSettlements.count
                    Text("\(count) \(count == 1 ? "transfer" : "transfers") needed to settle all balances.")
                }
            }

            if !store.settlements.isEmpty {
                Section("Recorded Settlements") {
                    ForEach(store.settlements) { settlement in
                        let sender = store.traveler(for: settlement.fromTravelerID)
                        let recipient = store.traveler(for: settlement.toTravelerID)

                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("\(sender.name) paid \(recipient.name)")
                                    .font(.headline)
                                    .foregroundStyle(.primary)

                                Text(CurrencyFormatting.formatFullDate(settlement.date))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)

                                if !settlement.note.isEmpty {
                                    Text(settlement.note)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Spacer(minLength: 8)

                            Text(CurrencyFormatting.formatEUR(cents: settlement.amountCents))
                                .font(.headline)
                                .monospacedDigit()
                                .foregroundStyle(Color("BalancePositive"))
                                .contentTransition(.numericText())
                        }
                        .padding(.vertical, 2)
                        .accessibilityElement(children: .combine)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                settlementPendingDeletion = settlement
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Balances")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    openDefaultSettlementSheet()
                } label: {
                    Label("Record Settlement", systemImage: "arrow.left.arrow.right")
                }
            }
        }
        .sheet(item: $activeSettlementDraft) { draft in
            RecordSettlementSheet(initialDraft: draft)
        }
        .confirmationDialog(
            "Delete Settlement?",
            isPresented: Binding(
                get: { settlementPendingDeletion != nil },
                set: { isPresented in
                    if !isPresented { settlementPendingDeletion = nil }
                }
            ),
            titleVisibility: .visible,
            presenting: settlementPendingDeletion
        ) { settlement in
            Button("Delete Settlement", role: .destructive) {
                withAnimation(reduceMotion ? nil : .snappy) {
                    store.deleteSettlement(id: settlement.id, undoManager: undoManager)
                }
                settlementPendingDeletion = nil
            }
            Button("Cancel", role: .cancel) {
                settlementPendingDeletion = nil
            }
        } message: { settlement in
            let sender = store.traveler(for: settlement.fromTravelerID).name
            let recipient = store.traveler(for: settlement.toTravelerID).name
            Text("The recorded \(CurrencyFormatting.formatEUR(cents: settlement.amountCents)) transfer from \(sender) to \(recipient) will be removed.")
        }
        .safeAreaInset(edge: .bottom) {
            if let deleted = store.lastDeletedSettlement {
                let sender = store.traveler(for: deleted.settlement.fromTravelerID).name
                let recipient = store.traveler(for: deleted.settlement.toTravelerID).name
                UndoBannerBar(
                    message: "Removed \(sender) → \(recipient) settlement",
                    onUndo: {
                        withAnimation(reduceMotion ? nil : .snappy) {
                            store.undoLastDeletedSettlement()
                        }
                    },
                    onDismiss: {
                        withAnimation(reduceMotion ? nil : .snappy) {
                            store.dismissDeletedSettlementUndo()
                        }
                    }
                )
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sensoryFeedback(.success, trigger: store.mutationCounter)
    }

    private func openDefaultSettlementSheet() {
        if let first = suggestedSettlements.first {
            activeSettlementDraft = SettlementDraft(
                fromTravelerID: first.from.id,
                toTravelerID: first.to.id,
                amountCents: first.amountCents
            )
        } else {
            let from = store.travelers.last?.id ?? SampleTripData.sam.id
            let to = store.currentUser.id
            activeSettlementDraft = SettlementDraft(
                fromTravelerID: from,
                toTravelerID: to,
                amountCents: 0
            )
        }
    }
}

private struct SuggestedSettlementRow: View {
    let suggestion: SuggestedSettlement
    let isAccessibilitySize: Bool
    let onRecord: () -> Void

    var body: some View {
        let layout = isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))

        layout {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(suggestion.from.name) pays \(suggestion.to.name)")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(CurrencyFormatting.formatEUR(cents: suggestion.amountCents))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Color.accentColor)
                    .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)

            if !isAccessibilitySize {
                Spacer(minLength: 8)
            }

            Button("Settle", action: onRecord)
                .buttonStyle(.bordered)
                .tint(Color.accentColor)
                .accessibilityLabel("Record settlement of \(CurrencyFormatting.formatEUR(cents: suggestion.amountCents)) from \(suggestion.from.name) to \(suggestion.to.name)")
        }
        .padding(.vertical, 2)
    }
}
