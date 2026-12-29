import SwiftUI

struct SettlementSheetDraft: Identifiable, Hashable {
    let id = UUID()
    let fromTravelerID: String
    let toTravelerID: String
    let amountCents: Int
}

struct RecordSettlementSheet: View {
    @Environment(TripStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let initialDraft: SettlementSheetDraft

    @State private var fromTravelerID: String
    @State private var toTravelerID: String
    @State private var amountText: String
    @State private var date: Date = .now
    @State private var notes: String = ""

    init(initialDraft: SettlementSheetDraft) {
        self.initialDraft = initialDraft
        self._fromTravelerID = State(initialValue: initialDraft.fromTravelerID)
        self._toTravelerID = State(initialValue: initialDraft.toTravelerID)
        self._amountText = State(
            initialValue: initialDraft.amountCents > 0
                ? CurrencyFormatter.editableAmountString(cents: initialDraft.amountCents)
                : ""
        )
    }

    private var parsedAmountCents: Int? {
        guard let cents = CurrencyFormatter.parseCents(from: amountText), cents > 0 else {
            return nil
        }
        return cents
    }

    private var matchingSuggestedAmountCents: Int? {
        store.suggestedTransfers.first {
            $0.from.id == fromTravelerID && $0.to.id == toTravelerID
        }?.amountCents
    }

    private var isValid: Bool {
        fromTravelerID != toTravelerID && parsedAmountCents != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Transfer Parties") {
                    Picker("From (Payer)", selection: $fromTravelerID) {
                        ForEach(store.travelers) { traveler in
                            Text(traveler.isCurrentUser ? "\(traveler.name) (You)" : traveler.name)
                                .tag(traveler.id)
                        }
                    }

                    Picker("To (Recipient)", selection: $toTravelerID) {
                        ForEach(store.travelers) { traveler in
                            Text(traveler.isCurrentUser ? "\(traveler.name) (You)" : traveler.name)
                                .tag(traveler.id)
                        }
                    }

                    if fromTravelerID == toTravelerID {
                        Label("Choose two different travelers.", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(TripTheme.negative)
                    }
                }

                Section {
                    HStack(spacing: 8) {
                        Text("€")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.secondary)
                        TextField("0.00", text: $amountText)
                            .font(.title2.weight(.bold).monospacedDigit())
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("settlementAmountField")
                    }
                    .padding(.vertical, 4)

                    if let suggested = matchingSuggestedAmountCents, suggested != parsedAmountCents {
                        Button {
                            amountText = CurrencyFormatter.editableAmountString(cents: suggested)
                        } label: {
                            Label(
                                "Use suggested amount (\(CurrencyFormatter.formatEUR(cents: suggested)))",
                                systemImage: "sparkles"
                            )
                            .font(.subheadline)
                        }
                    }
                } header: {
                    Text("Settlement Amount (EUR)")
                } footer: {
                    let fromName = store.traveler(for: fromTravelerID).name
                    let toName = store.traveler(for: toTravelerID).name
                    if let cents = parsedAmountCents, fromTravelerID != toTravelerID {
                        Text("\(fromName) pays \(toName) \(CurrencyFormatter.formatEUR(cents: cents)). Balances update immediately.")
                    } else {
                        Text("Enter the euro amount transferred between travelers.")
                    }
                }

                Section("Details") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Note (e.g., Revolut, Cash, Bank transfer)", text: $notes)
                }
            }
            .navigationTitle("Record Settlement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Record") {
                        guard let amountCents = parsedAmountCents else { return }
                        store.recordSettlement(
                            fromTravelerID: fromTravelerID,
                            toTravelerID: toTravelerID,
                            amountCents: amountCents,
                            date: date,
                            notes: notes
                        )
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!isValid)
                    .accessibilityIdentifier("confirmRecordSettlementButton")
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
