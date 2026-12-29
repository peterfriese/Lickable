import SwiftUI

struct SettlementDraft: Identifiable, Hashable {
    let id = UUID()
    let fromTravelerID: Traveler.ID
    let toTravelerID: Traveler.ID
    let amountCents: Int
}

struct RecordSettlementSheet: View {
    @Environment(TripStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let initialDraft: SettlementDraft

    @State private var fromID: Traveler.ID
    @State private var toID: Traveler.ID
    @State private var amountText: String
    @State private var date: Date = .now
    @State private var note: String = ""
    @State private var isConfirmingDiscard: Bool = false

    init(initialDraft: SettlementDraft) {
        self.initialDraft = initialDraft
        _fromID = State(initialValue: initialDraft.fromTravelerID)
        _toID = State(initialValue: initialDraft.toTravelerID)
        _amountText = State(initialValue: CurrencyFormatting.formatEditableAmount(cents: initialDraft.amountCents))
    }

    private var parsedAmountCents: Int {
        CurrencyFormatting.parseCents(from: amountText) ?? 0
    }

    private var isDifferentTravelers: Bool {
        fromID != toID
    }

    private var canRecord: Bool {
        isDifferentTravelers && parsedAmountCents > 0
    }

    private var hasUnsavedChanges: Bool {
        let initialFormatted = CurrencyFormatting.formatEditableAmount(cents: initialDraft.amountCents)
        return fromID != initialDraft.fromTravelerID
            || toID != initialDraft.toTravelerID
            || amountText != initialFormatted
            || !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Transfer Details") {
                    Picker("From", selection: $fromID) {
                        ForEach(store.travelers) { traveler in
                            Text(traveler.displayNameWithYou)
                                .tag(traveler.id)
                        }
                    }

                    Picker("To", selection: $toID) {
                        ForEach(store.travelers) { traveler in
                            Text(traveler.displayNameWithYou)
                                .tag(traveler.id)
                        }
                    }

                    HStack {
                        Text("Amount")
                        Spacer()
                        Text("€")
                            .foregroundStyle(.secondary)
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .frame(maxWidth: 140)
                    }

                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }

                if !isDifferentTravelers {
                    Section {
                        Label("Choose two different travelers for a settlement.", systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(Color("BalanceNegative"))
                    }
                }

                Section("Note") {
                    TextField("Optional note (e.g. bank transfer, cash)", text: $note)
                        .submitLabel(.done)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Record Settlement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasUnsavedChanges {
                            isConfirmingDiscard = true
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Record") {
                        record()
                    }
                    .disabled(!canRecord)
                }
            }
            .interactiveDismissDisabled(hasUnsavedChanges)
            .confirmationDialog(
                "Discard Settlement?",
                isPresented: $isConfirmingDiscard,
                titleVisibility: .visible
            ) {
                Button("Discard Settlement", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("This settlement transfer will not be recorded.")
            }
        }
    }

    private func record() {
        let settlement = Settlement(
            fromTravelerID: fromID,
            toTravelerID: toID,
            amountCents: parsedAmountCents,
            date: date,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        withAnimation(reduceMotion ? nil : .snappy) {
            store.recordSettlement(settlement)
        }
        dismiss()
    }
}
