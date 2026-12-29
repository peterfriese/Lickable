import SwiftUI

struct ExpensesOverviewView: View {
    @Environment(TripStore.self) private var store
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let onOpenBalances: () -> Void

    @State private var searchText: String = ""
    @State private var selectedCategory: ExpenseCategory?
    @State private var selectedPayerID: String = "all"
    @State private var isShowingAddExpense: Bool = false
    @State private var expensePendingDeletion: Expense?

    private var activePayerFilter: Traveler.ID? {
        selectedPayerID == "all" ? nil : selectedPayerID
    }

    private var hasActiveFilters: Bool {
        selectedCategory != nil || activePayerFilter != nil
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var displayedExpenses: [Expense] {
        store.filteredExpenses(
            searchText: searchText,
            category: selectedCategory,
            payerID: activePayerFilter
        )
    }

    private var groupedDays: [(day: Date, expenses: [Expense])] {
        store.groupedExpensesByDay(displayedExpenses)
    }

    var body: some View {
        List {
            if !isSearching {
                Section {
                    TripSummaryCard(
                        travelerCount: store.travelers.count,
                        totalSpendCents: store.totalSpendCents,
                        currentUserBalance: store.currentUserBalance,
                        sortedBalances: store.sortedBalancesForDisplay,
                        maxAbsoluteNetCents: store.maxAbsoluteNetCents
                    )

                    Button(action: onOpenBalances) {
                        HStack {
                            Text("View Balances & Settle Up")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                                .accessibilityHidden(true)
                        }
                    }
                    .tint(Color.accentColor)
                }
            }

            Section {
                Picker("Filter by Payer", selection: $selectedPayerID) {
                    Text("All").tag("all")
                    ForEach(store.travelers) { traveler in
                        Text(traveler.name).tag(traveler.id)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))

                if let selectedCategory {
                    HStack {
                        Label("Category: \(selectedCategory.title)", systemImage: selectedCategory.systemImage)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Button("Clear") {
                            withAnimation(reduceMotion ? nil : .snappy) {
                                self.selectedCategory = nil
                            }
                        }
                        .font(.subheadline.weight(.medium))
                    }
                }
            }

            if groupedDays.isEmpty {
                Section {
                    emptyStateView
                        .listRowBackground(Color.clear)
                }
            } else {
                ForEach(groupedDays, id: \.day) { group in
                    Section(CurrencyFormatting.formatShortDate(group.day)) {
                        ForEach(group.expenses) { expense in
                            NavigationLink(value: expense.id) {
                                ExpenseRowView(
                                    expense: expense,
                                    payer: store.traveler(for: expense.payerID),
                                    travelerCount: store.travelers.count,
                                    showDate: isSearching,
                                    showNotePreview: isSearching
                                )
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    expensePendingDeletion = expense
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(store.tripTitle)
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $searchText, prompt: "Search expenses or notes")
        .navigationDestination(for: Expense.ID.self) { expenseID in
            ExpenseDetailView(expenseID: expenseID)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        withAnimation(reduceMotion ? nil : .snappy) {
                            selectedCategory = nil
                        }
                    } label: {
                        if selectedCategory == nil {
                            Label("All Categories", systemImage: "checkmark")
                        } else {
                            Text("All Categories")
                        }
                    }

                    ForEach(ExpenseCategory.allCases) { category in
                        Button {
                            withAnimation(reduceMotion ? nil : .snappy) {
                                selectedCategory = category
                            }
                        } label: {
                            if selectedCategory == category {
                                Label(category.title, systemImage: "checkmark")
                            } else {
                                Label(category.title, systemImage: category.systemImage)
                            }
                        }
                    }
                } label: {
                    Label("Filter Category", systemImage: "line.3.horizontal.decrease")
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isShowingAddExpense = true
                } label: {
                    Label("Add Expense", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $isShowingAddExpense) {
            AddExpenseSheet()
        }
        .confirmationDialog(
            "Delete Expense?",
            isPresented: Binding(
                get: { expensePendingDeletion != nil },
                set: { isPresented in
                    if !isPresented { expensePendingDeletion = nil }
                }
            ),
            titleVisibility: .visible,
            presenting: expensePendingDeletion
        ) { expense in
            Button("Delete Expense", role: .destructive) {
                withAnimation(reduceMotion ? nil : .snappy) {
                    store.deleteExpense(id: expense.id, undoManager: undoManager)
                }
                expensePendingDeletion = nil
            }
            Button("Cancel", role: .cancel) {
                expensePendingDeletion = nil
            }
        } message: { expense in
            Text("\"\(expense.title)\" (\(CurrencyFormatting.formatEUR(cents: expense.amountCents))) will be removed and balances recalculated.")
        }
        .safeAreaInset(edge: .bottom) {
            if let deleted = store.lastDeletedExpense {
                UndoBannerBar(
                    message: "Deleted \"\(deleted.expense.title)\"",
                    onUndo: {
                        withAnimation(reduceMotion ? nil : .snappy) {
                            store.undoLastDeletedExpense()
                        }
                    },
                    onDismiss: {
                        withAnimation(reduceMotion ? nil : .snappy) {
                            store.dismissDeletedExpenseUndo()
                        }
                    }
                )
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .sensoryFeedback(.success, trigger: store.mutationCounter)
    }

    @ViewBuilder
    private var emptyStateView: some View {
        if isSearching {
            ContentUnavailableView.search(text: searchText)
        } else if hasActiveFilters {
            ContentUnavailableView {
                Label("No Matching Expenses", systemImage: "line.3.horizontal.decrease")
            } description: {
                Text("Try clearing the category or payer filter to see all trip expenses.")
            } actions: {
                Button("Show All Expenses") {
                    withAnimation(reduceMotion ? nil : .snappy) {
                        selectedCategory = nil
                        selectedPayerID = "all"
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        } else {
            ContentUnavailableView {
                Label("No Expenses Yet", systemImage: "list.bullet.rectangle.portrait")
            } description: {
                Text("Log your first shared expense for \(store.tripTitle) to track balances automatically.")
            } actions: {
                Button("Add Expense") {
                    isShowingAddExpense = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
}
