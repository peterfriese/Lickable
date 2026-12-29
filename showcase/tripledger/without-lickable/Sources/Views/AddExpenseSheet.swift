import SwiftUI

struct AddExpenseSheet: View {
    @Environment(TripStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var category: ExpenseCategory = .dining
    @State private var payerID: String = Traveler.maya.id
    @State private var splitMode: SplitMode = .equal
    @State private var selectedEqualParticipantIDs: Set<String> = Set(Traveler.kyotoTravelers.map(\.id))
    @State private var customAmountTexts: [String: String] = [:]
    @State private var date: Date = .now
    @State private var notes: String = ""
    @State private var isShowingDiscardConfirmation = false

    private var totalCents: Int {
        CurrencyFormatter.parseCents(from: amountText) ?? 0
    }

    private var orderedEqualParticipantIDs: [String] {
        store.travelers
            .map(\.id)
            .filter { selectedEqualParticipantIDs.contains($0) }
    }

    private var customAllocatedCents: Int {
        store.travelers.reduce(0) { sum, traveler in
            sum + (CurrencyFormatter.parseCents(from: customAmountTexts[traveler.id] ?? "") ?? 0)
        }
    }

    /// Positive = still needs to be allocated; Negative = over-allocated; 0 = exact match.
    private var remainingUnallocatedCents: Int {
        totalCents - customAllocatedCents
    }

    private var hasAnyInvalidCustomField: Bool {
        for traveler in store.travelers {
            let text = (customAmountTexts[traveler.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty && CurrencyFormatter.parseCents(from: text) == nil {
                return true
            }
        }
        return false
    }

    private var isSplitValid: Bool {
        guard totalCents > 0 else { return false }
        switch splitMode {
        case .equal:
            return !orderedEqualParticipantIDs.isEmpty
        case .custom:
            return !hasAnyInvalidCustomField && remainingUnallocatedCents == 0 && customAllocatedCents > 0
        }
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && isSplitValid
    }

    private var isDirty: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !amountText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || category != .dining
            || payerID != store.currentUser.id
            || splitMode != .equal
            || selectedEqualParticipantIDs != Set(store.travelers.map(\.id))
            || customAmountTexts.values.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    var body: some View {
        NavigationStack {
            Form {
                amountAndTitleSection
                categoryAndPayerSection
                splitSection
                dateAndNotesSection
            }
            .navigationTitle("Add Expense")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(isDirty)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if isDirty {
                            isShowingDiscardConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                    .accessibilityIdentifier("addExpenseCancelButton")
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveExpense()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                    .accessibilityIdentifier("addExpenseSaveButton")
                }
            }
            .confirmationDialog(
                "Discard Unsaved Expense?",
                isPresented: $isShowingDiscardConfirmation,
                titleVisibility: .visible
            ) {
                Button("Discard Changes", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("Your entered expense details will be lost if you cancel now.")
            }
            .onAppear {
                payerID = store.currentUser.id
                if selectedEqualParticipantIDs.isEmpty {
                    selectedEqualParticipantIDs = Set(store.travelers.map(\.id))
                }
            }
            .onChange(of: splitMode) { _, newMode in
                if newMode == .custom && customAllocatedCents == 0 && totalCents > 0 {
                    fillCustomAmountsEvenly()
                }
            }
        }
    }

    // MARK: - Form Sections

    private var amountAndTitleSection: some View {
        Section {
            HStack(spacing: 10) {
                Text("€")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                TextField("0.00", text: $amountText)
                    .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("expenseAmountField")
            }
            .padding(.vertical, 4)

            TextField("What was this for? (e.g., Matcha Cafe)", text: $title)
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier("expenseTitleField")
        } header: {
            Text("Expense")
        }
    }

    private var categoryAndPayerSection: some View {
        Section("Category & Payer") {
            Picker("Category", selection: $category) {
                ForEach(ExpenseCategory.allCases) { item in
                    Label(item.title, systemImage: item.systemImage)
                        .tag(item)
                }
            }
            .accessibilityIdentifier("expenseCategoryPicker")

            Picker("Paid by", selection: $payerID) {
                ForEach(store.travelers) { traveler in
                    Text(traveler.isCurrentUser ? "\(traveler.name) (You)" : traveler.name)
                        .tag(traveler.id)
                }
            }
            .accessibilityIdentifier("expensePayerPicker")
        }
    }

    private var splitSection: some View {
        Section {
            Picker("Split Mode", selection: $splitMode) {
                ForEach(SplitMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("splitModePicker")

            switch splitMode {
            case .equal:
                equalSplitRows
            case .custom:
                customSplitRows
            }
        } header: {
            Text("Split Between Travelers")
        }
    }

    @ViewBuilder
    private var equalSplitRows: some View {
        let previewSplits = SettlementEngine.equalSplits(
            totalCents: totalCents,
            participantIDs: orderedEqualParticipantIDs,
            payerID: payerID
        )

        ForEach(store.travelers) { traveler in
            let isIncluded = selectedEqualParticipantIDs.contains(traveler.id)
            let previewShare = previewSplits.first(where: { $0.travelerID == traveler.id })?.amountCents ?? 0

            Button {
                withAnimation(.snappy) {
                    if isIncluded {
                        selectedEqualParticipantIDs.remove(traveler.id)
                    } else {
                        selectedEqualParticipantIDs.insert(traveler.id)
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: isIncluded ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isIncluded ? TripTheme.brandAccent : .secondary)

                    TravelerAvatar(traveler: traveler, size: 28)

                    Text(traveler.isCurrentUser ? "\(traveler.name) (You)" : traveler.name)
                        .foregroundStyle(.primary)

                    Spacer()

                    if isIncluded && totalCents > 0 {
                        Text(CurrencyFormatter.formatEUR(cents: previewShare))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .buttonStyle(.plain)
        }

        if orderedEqualParticipantIDs.isEmpty {
            Label("Select at least one traveler to split with.", systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(TripTheme.negative)
        }
    }

    @ViewBuilder
    private var customSplitRows: some View {
        // Live validation status row
        customAllocationBanner

        ForEach(store.travelers) { traveler in
            HStack(spacing: 12) {
                TravelerAvatar(traveler: traveler, size: 28)

                Text(traveler.isCurrentUser ? "\(traveler.name) (You)" : traveler.name)
                    .font(.body)

                Spacer()

                HStack(spacing: 4) {
                    Text("€")
                        .foregroundStyle(.secondary)
                    TextField(
                        "0.00",
                        text: Binding(
                            get: { customAmountTexts[traveler.id] ?? "" },
                            set: { customAmountTexts[traveler.id] = $0 }
                        )
                    )
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.body.weight(.semibold).monospacedDigit())
                    .frame(width: 88)
                    .accessibilityIdentifier("customSplitField_\(traveler.name)")
                }
            }
        }

        if totalCents > 0 {
            HStack(spacing: 12) {
                Button("Split Evenly") {
                    fillCustomAmountsEvenly()
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.bordered)
                .tint(TripTheme.brandAccent)

                if remainingUnallocatedCents > 0 {
                    Button("Assign Rest to \(store.traveler(for: payerID).name)") {
                        let current = CurrencyFormatter.parseCents(from: customAmountTexts[payerID] ?? "") ?? 0
                        customAmountTexts[payerID] = CurrencyFormatter.editableAmountString(
                            cents: current + remainingUnallocatedCents
                        )
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered)
                    .tint(TripTheme.brandAccent)
                }
            }
        }
    }

    private var customAllocationBanner: some View {
        let statusColor: Color
        let iconName: String
        let message: String

        if totalCents <= 0 {
            statusColor = .secondary
            iconName = "info.circle"
            message = "Enter a total amount above to validate custom shares."
        } else if hasAnyInvalidCustomField {
            statusColor = TripTheme.negative
            iconName = "exclamationmark.triangle.fill"
            message = "Enter valid euro amounts for each traveler."
        } else if remainingUnallocatedCents > 0 {
            statusColor = TripTheme.negative
            iconName = "exclamationmark.circle.fill"
            message = "\(CurrencyFormatter.formatEUR(cents: remainingUnallocatedCents)) remaining to allocate"
        } else if remainingUnallocatedCents < 0 {
            statusColor = TripTheme.negative
            iconName = "exclamationmark.triangle.fill"
            message = "\(CurrencyFormatter.formatEUR(cents: -remainingUnallocatedCents)) over total amount"
        } else {
            statusColor = TripTheme.positive
            iconName = "checkmark.circle.fill"
            message = "Exact match · €0.00 remaining"
        }

        return HStack(spacing: 8) {
            Image(systemName: iconName)
                .foregroundStyle(statusColor)
            Text(message)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(statusColor)
                .contentTransition(.numericText())
            Spacer()
        }
        .padding(.vertical, 2)
        .accessibilityIdentifier("customSplitValidationBanner")
    }

    private var dateAndNotesSection: some View {
        Section("Date & Notes") {
            DatePicker("Date", selection: $date, displayedComponents: .date)
            TextField("Optional note (e.g., receipt details, seat numbers)", text: $notes, axis: .vertical)
                .lineLimit(2...4)
                .accessibilityIdentifier("expenseNotesField")
        }
    }

    // MARK: - Helpers

    private func fillCustomAmountsEvenly() {
        let splits = SettlementEngine.equalSplits(
            totalCents: totalCents,
            participantIDs: store.travelers.map(\.id),
            payerID: payerID
        )
        for split in splits {
            customAmountTexts[split.travelerID] = CurrencyFormatter.editableAmountString(cents: split.amountCents)
        }
    }

    private func saveExpense() {
        guard canSave else { return }

        let finalSplits: [ExpenseSplit]
        switch splitMode {
        case .equal:
            finalSplits = SettlementEngine.equalSplits(
                totalCents: totalCents,
                participantIDs: orderedEqualParticipantIDs,
                payerID: payerID
            )
        case .custom:
            finalSplits = store.travelers.compactMap { traveler in
                let cents = CurrencyFormatter.parseCents(from: customAmountTexts[traveler.id] ?? "") ?? 0
                guard cents > 0 else { return nil }
                return ExpenseSplit(travelerID: traveler.id, amountCents: cents)
            }
        }

        store.addExpense(
            title: title,
            amountCents: totalCents,
            category: category,
            payerID: payerID,
            splitMode: splitMode,
            splits: finalSplits,
            date: date,
            notes: notes
        )
        dismiss()
    }
}
