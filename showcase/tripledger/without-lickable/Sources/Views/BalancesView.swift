import SwiftUI

struct BalancesView: View {
    @Environment(TripStore.self) private var store

    @State private var settlementDraft: SettlementSheetDraft?
    @State private var settlementPendingDelete: Settlement?

    private var maxAbsNetCents: Int {
        max(store.balances.map { abs($0.netBalanceCents) }.max() ?? 1, 1)
    }

    var body: some View {
        List {
            // Section 1: Simplified Settlements (actionable top priority or right after balances)
            // Let's put Per-Traveler Net Balances first, then Simplified Settlements, then Settled History
            // matching the exact reading flow requested.
            Section {
                ForEach(store.balances) { balance in
                    TravelerBalanceRow(
                        balance: balance,
                        maxAbsNetCents: maxAbsNetCents
                    )
                    .padding(.vertical, 4)
                }
            } header: {
                HStack {
                    Text("Traveler Balances")
                    Spacer()
                    Text("Total \(CurrencyFormatter.formatEUR(cents: store.totalTripSpendCents))")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text("Positive amounts (green) are owed to that traveler. Negative amounts (red) are owed to the group.")
            }

            Section {
                if store.suggestedTransfers.isEmpty {
                    allSettledView
                } else {
                    ForEach(store.suggestedTransfers) { transfer in
                        SuggestedTransferRow(transfer: transfer) {
                            settlementDraft = SettlementSheetDraft(
                                fromTravelerID: transfer.from.id,
                                toTravelerID: transfer.to.id,
                                amountCents: transfer.amountCents
                            )
                        }
                    }
                }

                Button {
                    let firstSuggestion = store.suggestedTransfers.first
                    settlementDraft = SettlementSheetDraft(
                        fromTravelerID: firstSuggestion?.from.id ?? Traveler.sam.id,
                        toTravelerID: firstSuggestion?.to.id ?? Traveler.maya.id,
                        amountCents: firstSuggestion?.amountCents ?? 0
                    )
                } label: {
                    HStack(spacing: 6) {
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                        Text("Record Settlement")
                        Spacer()
                    }
                    .font(.body.weight(.semibold))
                    .padding(.vertical, 4)
                }
                .foregroundStyle(TripTheme.brandAccent)
                .accessibilityIdentifier("recordSettlementButton")
            } header: {
                HStack {
                    Text("Simplified Settlements")
                    Spacer()
                    if !store.suggestedTransfers.isEmpty {
                        Text("\(store.suggestedTransfers.count) \(store.suggestedTransfers.count == 1 ? "transfer" : "transfers")")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            } footer: {
                if !store.suggestedTransfers.isEmpty {
                    Text("Minimum number of transfers required so everyone reaches €0.00.")
                }
            }

            if !store.settlements.isEmpty {
                Section {
                    ForEach(store.settlements) { settlement in
                        RecordedSettlementRow(
                            settlement: settlement,
                            from: store.traveler(for: settlement.fromTravelerID),
                            to: store.traveler(for: settlement.toTravelerID)
                        )
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                settlementPendingDelete = settlement
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }
                } header: {
                    Text("Recorded Settlements")
                } footer: {
                    Text("Swipe left on a recorded settlement to remove it and restore prior balances.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Balances & Settle Up")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    let firstSuggestion = store.suggestedTransfers.first
                    settlementDraft = SettlementSheetDraft(
                        fromTravelerID: firstSuggestion?.from.id ?? Traveler.sam.id,
                        toTravelerID: firstSuggestion?.to.id ?? Traveler.maya.id,
                        amountCents: firstSuggestion?.amountCents ?? 0
                    )
                } label: {
                    Label("Record Settlement", systemImage: "eurosign.arrow.trianglehead.counterclockwise.rotate.90")
                }
                .buttonStyle(.glassProminent)
                .tint(TripTheme.brandAccent)
                .accessibilityIdentifier("recordSettlementToolbarButton")
            }
        }
        .sheet(item: $settlementDraft) { draft in
            RecordSettlementSheet(initialDraft: draft)
        }
        .confirmationDialog(
            "Remove Recorded Settlement?",
            isPresented: Binding(
                get: { settlementPendingDelete != nil },
                set: { if !$0 { settlementPendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let pending = settlementPendingDelete {
                Button("Remove Settlement", role: .destructive) {
                    store.deleteSettlement(id: pending.id)
                    settlementPendingDelete = nil
                }
            }
            Button("Cancel", role: .cancel) {
                settlementPendingDelete = nil
            }
        } message: {
            Text("Removing this transfer will revert the affected travelers' balances.")
        }
    }

    private var allSettledView: some View {
        HStack(spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
                .font(.title2)
                .foregroundStyle(TripTheme.positive)

            VStack(alignment: .leading, spacing: 3) {
                Text("All Settled Up")
                    .font(.headline)
                Text("Everyone's net balance is €0.00. No transfers needed.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
        .accessibilityIdentifier("allSettledBanner")
    }
}

// MARK: - Traveler Balance Row

private struct TravelerBalanceRow: View {
    let balance: TravelerBalance
    let maxAbsNetCents: Int

    var body: some View {
        let net = balance.netBalanceCents
        let color = TripTheme.balanceColor(for: net)
        let ratio = min(1.0, CGFloat(abs(net)) / CGFloat(maxAbsNetCents))

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                TravelerAvatar(traveler: balance.traveler, size: 38)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(balance.traveler.name)
                            .font(.headline)
                        if balance.traveler.isCurrentUser {
                            Text("You")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(TripTheme.brandAccent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(TripTheme.brandAccent.opacity(0.14), in: Capsule())
                        }
                    }

                    Text(statusSubtitle(for: net))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(color)
                }

                Spacer()

                Text(
                    net == 0
                        ? "€0.00"
                        : CurrencyFormatter.formatEUR(cents: net, showPlusSign: true)
                )
                .font(.title3.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
                .contentTransition(.numericText())
                .accessibilityIdentifier("balanceAmount_\(balance.traveler.name)")
            }

            // Proportional diverging balance bar anchored at center 0
            GeometryReader { proxy in
                let halfWidth = proxy.size.width / 2
                let barWidth = max(net == 0 ? 0 : 6, halfWidth * ratio)

                ZStack(alignment: .center) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.12))
                        .frame(height: 8)

                    // Center zero-axis tick
                    Capsule()
                        .fill(Color.secondary.opacity(0.4))
                        .frame(width: 2, height: 14)

                    if net > 0 {
                        Capsule()
                            .fill(color)
                            .frame(width: barWidth, height: 8)
                            .offset(x: barWidth / 2)
                    } else if net < 0 {
                        Capsule()
                            .fill(color)
                            .frame(width: barWidth, height: 8)
                            .offset(x: -barWidth / 2)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(height: 16)

            // Paid vs Fair Share (+ Settled when non-zero)
            HStack(spacing: 16) {
                metricLabel(title: "Paid", cents: balance.paidCents)
                metricLabel(title: "Fair Share", cents: balance.fairShareCents)

                let netSettled = balance.settledSentCents - balance.settledReceivedCents
                if netSettled != 0 {
                    metricLabel(
                        title: netSettled > 0 ? "Settled Out" : "Settled In",
                        cents: abs(netSettled)
                    )
                }
                Spacer(minLength: 0)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: net)
    }

    private func statusSubtitle(for net: Int) -> String {
        if net > 0 {
            return "Is owed \(CurrencyFormatter.formatEUR(cents: net))"
        } else if net < 0 {
            return "Owes \(CurrencyFormatter.formatEUR(cents: -net))"
        } else {
            return "Settled up"
        }
    }

    private func metricLabel(title: String, cents: Int) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(CurrencyFormatter.formatEUR(cents: cents))
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
                .contentTransition(.numericText())
        }
    }
}

// MARK: - Suggested Transfer Row

private struct SuggestedTransferRow: View {
    let transfer: SuggestedTransfer
    let onSettle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                TravelerAvatar(traveler: transfer.from, size: 30)
                Image(systemName: "arrow.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                TravelerAvatar(traveler: transfer.to, size: 30)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("\(transfer.from.name) pays \(transfer.to.name)")
                    .font(.subheadline.weight(.semibold))
                Text(CurrencyFormatter.formatEUR(cents: transfer.amountCents))
                    .font(.headline.weight(.bold).monospacedDigit())
                    .foregroundStyle(TripTheme.brandAccent)
                    .contentTransition(.numericText())
            }

            Spacer(minLength: 8)

            Button("Settle", action: onSettle)
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.borderedProminent)
                .tint(TripTheme.brandAccent)
                .controlSize(.small)
                .accessibilityIdentifier("settleTransfer_\(transfer.from.name)_\(transfer.to.name)")
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Recorded Settlement Row

private struct RecordedSettlementRow: View {
    let settlement: Settlement
    let from: Traveler
    let to: Traveler

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(TripTheme.positive)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(from.name) paid \(to.name)")
                    .font(.subheadline.weight(.semibold))

                HStack(spacing: 6) {
                    Text(settlement.date.formatted(.dateTime.month(.abbreviated).day().year()))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !settlement.notes.isEmpty {
                        Text("·")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        Text(settlement.notes)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            Text(CurrencyFormatter.formatEUR(cents: settlement.amountCents))
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(TripTheme.positive)
        }
        .padding(.vertical, 2)
    }
}
