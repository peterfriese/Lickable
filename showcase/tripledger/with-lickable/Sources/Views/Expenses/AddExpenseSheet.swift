import SwiftUI

struct AddExpenseSheet: View {
    @Environment(TripStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var category: ExpenseCategory = .dining
    @State private var payerID: Traveler.ID = SampleTripData.maya.id
    @State private var splitMode: SplitMode = .equal
    @State private var customAmountTexts: [Traveler.ID: String] = [:]
    @State private var date: Date = SampleTripData.kyotoDate(month: 11, day: 15, hour: 19)
    @State private var notes: String = ""
    @State private var isConfirmingDiscard: Bool = false

    private var parsedTotalCents: Int {
        CurrencyFormatting.parseCents(from: amountText) ?? 0
    }

    private var customSharesCents: [Traveler.ID: Int] {
        var shares: [Traveler.ID: Int] = [:]
        for traveler in store.travelers {
            let text = customAmountTexts[traveler.id] ?? ""
            shares[traveler.id] = CurrencyFormatting.parseCents(from: text) ?? 0
        }
        return shares
    }

    private var allocatedCustomCents: Int {
        customSharesCents.values.reduce(0, +)
    }

    private var remainingCustomCents: Int {
        parsedTotalCents - allocatedCustomCents
    }

    private var equalPreviewShares: [(traveler: Traveler, cents: Int)] {
        let previewExpense = Expense(
            title: title,
            amountCents: parsedTotalCents,
            category: category,
            payerID: payerID,
            splitMode: .equal,
            participantIDs: store.travelers.map(\.id),
            date: date
        )
        return previewExpense.itemizedSharesCents(orderedBy: store.travelers)
    }

    private var hasUnsavedChanges: Bool {
        let hasCustomInput = customAmountTexts.values.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !amountText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || hasCustomInput
    }

    private var canSave: Bool {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, parsedTotalCents > 0 else { return false }
        switch splitMode {
        case .equal:
            return true
        case .custom:
            return remainingCustomCents == 0
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Expense Details") {
                    TextField("Title (e.g. Kyoto Station Coffee)", text: $title)
                        .submitLabel(.next)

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

                    Picker("Category", selection: $category) {
                        ForEach(ExpenseCategory.allCases) { item in
                            Label(item.title, systemImage: item.systemImage)
                                .tag(item)
                        }
                    }

                    Picker("Paid By", selection: $payerID) {
                        ForEach(store.travelers) { traveler in
                            Text(traveler.displayNameWithYou)
                                .tag(traveler.id)
                        }
                    }

                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }

                Section {
                    Picker("Split Mode", selection: $splitMode) {
                        ForEach(SplitMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    switch splitMode {
                    case .equal:
                        ForEach(equalPreviewShares, id: \.traveler.id) { entry in
                            HStack {
                                Text(entry.traveler.displayNameWithYou)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text(CurrencyFormatting.formatEUR(cents: entry.cents))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                    .contentTransition(.numericText())
                            }
                            .accessibilityElement(children: .combine)
                        }

                    case .custom:
                        ForEach(store.travelers) { traveler in
                            HStack {
                                Text(traveler.displayNameWithYou)
                                Spacer()
                                Text("€")
                                    .foregroundStyle(.secondary)
                                TextField("0.00", text: customBinding(for: traveler.id))
                                    .keyboardType(.decimalPad)
                                    .multilineTextAlignment(.trailing)
                                    .monospacedDigit()
                                    .frame(maxWidth: 120)
                            }
                        }

                        customAllocationStatusRow
                    }
                } header: {
                    Text("Split")
                } footer: {
                    if splitMode == .custom && parsedTotalCents > 0 && remainingCustomCents != 0 {
                        Button("Split Equally Instead") {
                            distributeEquallyIntoCustomFields()
                        }
                        .font(.footnote.weight(.medium))
                    }
                }

                Section("Notes") {
                    TextField("Optional note (e.g. receipt details)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Expense")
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
                    Button("Save") {
                        saveExpense()
                    }
                    .disabled(!canSave)
                }
            }
            .interactiveDismissDisabled(hasUnsavedChanges)
            .confirmationDialog(
                "Discard New Expense?",
                isPresented: $isConfirmingDiscard,
                titleVisibility: .visible
            ) {
                Button("Discard Expense", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("Your entered expense details will not be saved.")
            }
        }
    }

    @ViewBuilder
    private var customAllocationStatusRow: some View {
        let statusColor: Color = {
            if parsedTotalCents == 0 {
                return Color("BalanceNeutral")
            } else if remainingCustomCents == 0 {
                return Color("BalancePositive")
            } else {
                return Color("BalanceNegative")
            }
        }()

        let statusText: String = {
            if parsedTotalCents == 0 {
                return "Enter a total amount above"
            } else if remainingCustomCents == 0 {
                return "Fully allocated (\(CurrencyFormatting.formatEUR(cents: parsedTotalCents)))"
            } else if remainingCustomCents > 0 {
                return "\(CurrencyFormatting.formatEUR(cents: remainingCustomCents)) remaining to allocate"
            } else {
                return "\(CurrencyFormatting.formatEUR(cents: abs(remainingCustomCents))) over total amount"
            }
        }()

        HStack {
            Image(systemName: remainingCustomCents == 0 && parsedTotalCents > 0 ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundStyle(statusColor)
                .accessibilityHidden(true)

            Text(statusText)
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(statusColor)
                .contentTransition(.numericText())
        }
        .accessibilityElement(children: .combine)
    }

    private func customBinding(for travelerID: Traveler.ID) -> Binding<String> {
        Binding(
            get: { customAmountTexts[travelerID] ?? "" },
            set: { customAmountTexts[travelerID] = $0 }
        )
    }

    private func distributeEquallyIntoCustomFields() {
        let preview = equalPreviewShares
        var updated: [Traveler.ID: String] = [:]
        for entry in preview {
            updated[entry.traveler.id] = CurrencyFormatting.formatEditableAmount(cents: entry.cents)
        }
        withAnimation(reduceMotion ? nil : .snappy) {
            customAmountTexts = updated
        }
    }

    private func saveExpense() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let allIDs = store.travelers.map(\.id)

        let newExpense = Expense(
            title: trimmedTitle,
            amountCents: parsedTotalCents,
            category: category,
            payerID: payerID,
            splitMode: splitMode,
            participantIDs: allIDs,
            customSharesCents: splitMode == .custom ? customSharesCents : [:],
            date: date,
            notes: trimmedNotes
        )

        withAnimation(reduceMotion ? nil : .snappy) {
            store.addExpense(newExpense)
        }
        dismiss()
    }
}
