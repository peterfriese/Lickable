import SwiftUI

struct ExpensesOverviewView: View {
    @Environment(TripStore.self) private var store

    let onOpenBalances: () -> Void
    let onAddExpense: () -> Void

    @State private var searchText = ""
    @State private var selectedCategory: ExpenseCategory?
    @State private var selectedPayerID: String?
    @State private var expensePendingDelete: Expense?
    @State private var isShowingResetConfirmation = false

    private var hasActiveFilters: Bool {
        selectedCategory != nil || selectedPayerID != nil || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var sections: [ExpenseDateSection] {
        store.filteredSections(
            searchText: searchText,
            selectedCategory: selectedCategory,
            selectedPayerID: selectedPayerID
        )
    }

    var body: some View {
        List {
            Section {
                TripSummaryCard(
                    tripName: store.tripName,
                    travelersCount: store.travelers.count,
                    currencyCode: store.currencyCode,
                    totalSpendCents: store.totalTripSpendCents,
                    currentUserBalance: store.currentUserBalance,
                    balances: store.balances,
                    onOpenBalances: onOpenBalances,
                    onAddExpense: onAddExpense
                )
                .listRowInsets(EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
            }

            Section {
                FilterControlsView(
                    travelers: store.travelers,
                    selectedPayerID: $selectedPayerID,
                    selectedCategory: $selectedCategory
                )
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                .listRowBackground(Color.clear)
            }

            if sections.isEmpty {
                Section {
                    emptyStateView
                        .listRowBackground(Color.clear)
                }
            } else {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.expenses) { expense in
                            NavigationLink(value: expense.id) {
                                ExpenseRowView(
                                    expense: expense,
                                    payer: store.traveler(for: expense.payerID)
                                )
                            }
                            .accessibilityIdentifier("expenseRow_\(expense.title)")
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    expensePendingDelete = expense
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text(section.dayDate.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(CurrencyFormatter.formatEUR(cents: section.subtotalCents))
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        .textCase(nil)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .navigationTitle(store.tripName)
        .navigationBarTitleDisplayMode(.large)
        .searchable(
            text: $searchText,
            placement: .navigationBarDrawer(displayMode: .automatic),
            prompt: "Search expenses or notes"
        )
        .navigationDestination(for: UUID.self) { expenseID in
            ExpenseDetailView(expenseID: expenseID)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button {
                        onOpenBalances()
                    } label: {
                        Label("Balances & Settle Up", systemImage: "arrow.left.arrow.right")
                    }

                    Divider()

                    Button(role: .destructive) {
                        isShowingResetConfirmation = true
                    } label: {
                        Label("Reset Sample Trip", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .accessibilityLabel("Trip Options")
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onAddExpense) {
                    Label("Add Expense", systemImage: "plus")
                }
                .buttonStyle(.glassProminent)
                .tint(TripTheme.brandAccent)
                .accessibilityIdentifier("addExpenseToolbarButton")
            }
        }
        .confirmationDialog(
            deleteDialogTitle,
            isPresented: Binding(
                get: { expensePendingDelete != nil },
                set: { if !$0 { expensePendingDelete = nil } }
            ),
            titleVisibility: .visible
        ) {
            if let pending = expensePendingDelete {
                Button("Delete Expense", role: .destructive) {
                    store.deleteExpense(id: pending.id)
                    expensePendingDelete = nil
                }
            }
            Button("Cancel", role: .cancel) {
                expensePendingDelete = nil
            }
        } message: {
            Text("You can tap Undo right after deleting to restore this expense.")
        }
        .alert("Reset Kyoto Autumn 2026?", isPresented: $isShowingResetConfirmation) {
            Button("Reset Sample Data", role: .destructive) {
                selectedCategory = nil
                selectedPayerID = nil
                searchText = ""
                store.resetToSampleData()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This restores the 8 original Kyoto trip expenses and clears recorded settlements.")
        }
    }

    private var deleteDialogTitle: String {
        if let pending = expensePendingDelete {
            return "Delete \"\(pending.title)\"?"
        }
        return "Delete Expense?"
    }

    @ViewBuilder
    private var emptyStateView: some View {
        if hasActiveFilters {
            ContentUnavailableView {
                Label("No Matching Expenses", systemImage: "magnifyingglass")
            } description: {
                Text("Try clearing a category, payer filter, or search term.")
            } actions: {
                Button("Clear Filters") {
                    withAnimation(.snappy) {
                        searchText = ""
                        selectedCategory = nil
                        selectedPayerID = nil
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(TripTheme.brandAccent)
            }
            .padding(.vertical, 24)
        } else {
            ContentUnavailableView {
                Label("No Expenses Yet", systemImage: "eurosign.circle")
            } description: {
                Text("Log your first shared trip expense to start tracking balances.")
            } actions: {
                Button("Add Expense", action: onAddExpense)
                    .buttonStyle(.borderedProminent)
                    .tint(TripTheme.brandAccent)
            }
            .padding(.vertical, 24)
        }
    }
}

// MARK: - Trip Summary Card

private struct TripSummaryCard: View {
    let tripName: String
    let travelersCount: Int
    let currencyCode: String
    let totalSpendCents: Int
    let currentUserBalance: TravelerBalance
    let balances: [TravelerBalance]
    let onOpenBalances: () -> Void
    let onAddExpense: () -> Void

    private var maxAbsNetCents: Int {
        max(balances.map { abs($0.netBalanceCents) }.max() ?? 1, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Top metadata row
            HStack {
                Label("\(travelersCount) travelers · \(currencyCode) €", systemImage: "person.3.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                currentUserStatusBadge
            }

            // Spend KPIs
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Total Trip Spend")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(CurrencyFormatter.formatEUR(cents: totalSpendCents))
                        .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                        .accessibilityIdentifier("totalTripSpendValue")
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 3) {
                    Text("Your Share (\(currentUserBalance.traveler.name))")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(CurrencyFormatter.formatEUR(cents: currentUserBalance.fairShareCents))
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                        .accessibilityIdentifier("yourShareValue")
                }
            }

            Divider()

            // Compact who is owed vs who owes breakdown
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Owed vs. Owes")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)

                    Spacer()

                    Button(action: onOpenBalances) {
                        HStack(spacing: 3) {
                            Text("Settle Up")
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.bold))
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(TripTheme.brandAccent)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("summarySettleUpButton")
                }

                VStack(spacing: 7) {
                    ForEach(balances) { item in
                        MiniBalanceStripRow(
                            balance: item,
                            maxAbsNetCents: maxAbsNetCents
                        )
                    }
                }
            }

            // Prominent inline action to add expense
            Button(action: onAddExpense) {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Expense")
                }
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 12))
            .tint(TripTheme.brandAccent)
            .accessibilityIdentifier("summaryAddExpenseButton")
        }
    }

    private var currentUserStatusBadge: some View {
        let net = currentUserBalance.netBalanceCents
        let text: String
        if net > 0 {
            text = "You're owed \(CurrencyFormatter.formatEUR(cents: net))"
        } else if net < 0 {
            text = "You owe \(CurrencyFormatter.formatEUR(cents: -net))"
        } else {
            text = "All settled"
        }
        let color = TripTheme.balanceColor(for: net)

        return Text(text)
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(color)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(color.opacity(0.14), in: Capsule())
            .contentTransition(.numericText())
    }
}

private struct MiniBalanceStripRow: View {
    let balance: TravelerBalance
    let maxAbsNetCents: Int

    var body: some View {
        let net = balance.netBalanceCents
        let color = TripTheme.balanceColor(for: net)
        let ratio = min(1.0, CGFloat(abs(net)) / CGFloat(maxAbsNetCents))

        HStack(spacing: 8) {
            TravelerAvatar(traveler: balance.traveler, size: 22)

            Text(balance.traveler.isCurrentUser ? "\(balance.traveler.name) (You)" : balance.traveler.name)
                .font(.caption.weight(balance.traveler.isCurrentUser ? .semibold : .medium))
                .frame(width: 82, alignment: .leading)
                .lineLimit(1)

            // Center-anchored diverging mini bar
            GeometryReader { proxy in
                let halfWidth = proxy.size.width / 2
                let barWidth = max(net == 0 ? 0 : 4, halfWidth * ratio)

                ZStack(alignment: .center) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.12))
                        .frame(height: 6)

                    Rectangle()
                        .fill(Color.secondary.opacity(0.35))
                        .frame(width: 1, height: 10)

                    if net > 0 {
                        Capsule()
                            .fill(color)
                            .frame(width: barWidth, height: 6)
                            .offset(x: barWidth / 2)
                    } else if net < 0 {
                        Capsule()
                            .fill(color)
                            .frame(width: barWidth, height: 6)
                            .offset(x: -barWidth / 2)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(height: 12)

            Text(
                net == 0
                    ? "€0.00"
                    : CurrencyFormatter.formatEUR(cents: net, showPlusSign: true)
            )
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(color)
            .frame(width: 72, alignment: .trailing)
            .contentTransition(.numericText())
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: net)
    }
}

// MARK: - Filter Controls

private struct FilterControlsView: View {
    let travelers: [Traveler]
    @Binding var selectedPayerID: String?
    @Binding var selectedCategory: ExpenseCategory?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Payer filter pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(
                        title: "All Payers",
                        systemImage: "person.2",
                        isSelected: selectedPayerID == nil,
                        tint: TripTheme.brandAccent
                    ) {
                        withAnimation(.snappy) { selectedPayerID = nil }
                    }
                    .accessibilityIdentifier("payerFilter_All")

                    ForEach(travelers) { traveler in
                        FilterChip(
                            title: traveler.name,
                            systemImage: nil,
                            isSelected: selectedPayerID == traveler.id,
                            tint: TripTheme.travelerColor(traveler)
                        ) {
                            withAnimation(.snappy) {
                                selectedPayerID = (selectedPayerID == traveler.id) ? nil : traveler.id
                            }
                        }
                        .accessibilityIdentifier("payerFilter_\(traveler.name)")
                    }
                }
                .padding(.horizontal, 4)
            }

            // Category filter pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(
                        title: "All Categories",
                        systemImage: "square.grid.2x2",
                        isSelected: selectedCategory == nil,
                        tint: TripTheme.brandAccent
                    ) {
                        withAnimation(.snappy) { selectedCategory = nil }
                    }
                    .accessibilityIdentifier("categoryFilter_All")

                    ForEach(ExpenseCategory.allCases) { category in
                        FilterChip(
                            title: category.title,
                            systemImage: category.systemImage,
                            isSelected: selectedCategory == category,
                            tint: TripTheme.categoryColor(category)
                        ) {
                            withAnimation(.snappy) {
                                selectedCategory = (selectedCategory == category) ? nil : category
                            }
                        }
                        .accessibilityIdentifier("categoryFilter_\(category.title)")
                    }
                }
                .padding(.horizontal, 4)
            }
        }
    }
}

private struct FilterChip: View {
    let title: String
    let systemImage: String?
    let isSelected: Bool
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption.weight(.semibold))
                }
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                isSelected ? AnyShapeStyle(tint) : AnyShapeStyle(TripTheme.cardBackground),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? Color.clear : Color.secondary.opacity(0.22), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
