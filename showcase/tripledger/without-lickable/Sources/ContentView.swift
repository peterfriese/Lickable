import SwiftUI

enum TripTab: Hashable {
    case expenses
    case balances
}

struct ContentView: View {
    @Environment(TripStore.self) private var store

    @State private var selectedTab: TripTab = .expenses
    @State private var isShowingAddExpense = false

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Expenses", systemImage: "list.bullet.rectangle.portrait", value: TripTab.expenses) {
                NavigationStack {
                    ExpensesOverviewView(
                        onOpenBalances: {
                            selectedTab = .balances
                        },
                        onAddExpense: {
                            isShowingAddExpense = true
                        }
                    )
                }
            }

            Tab("Balances", systemImage: "arrow.left.arrow.right.circle", value: TripTab.balances) {
                NavigationStack {
                    BalancesView()
                }
            }
            .badge(store.suggestedTransfers.count)
        }
        .tint(TripTheme.brandAccent)
        .sheet(isPresented: $isShowingAddExpense) {
            AddExpenseSheet()
        }
        .overlay(alignment: .bottom) {
            if let deleted = store.recentlyDeletedExpense {
                UndoExpenseBanner(
                    expenseTitle: deleted.expense.title,
                    onUndo: {
                        store.undoLastDelete()
                    },
                    onDismiss: {
                        store.dismissUndoBanner()
                    }
                )
                .padding(.bottom, 76)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.recentlyDeletedExpense)
    }
}
