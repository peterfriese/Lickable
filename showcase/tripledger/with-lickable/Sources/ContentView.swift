import SwiftUI

enum AppTab: Hashable {
    case expenses
    case balances
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .expenses

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Expenses", systemImage: "list.bullet.rectangle.portrait", value: AppTab.expenses) {
                NavigationStack {
                    ExpensesOverviewView {
                        selectedTab = .balances
                    }
                }
            }

            Tab("Balances", systemImage: "scale.3d", value: AppTab.balances) {
                NavigationStack {
                    BalancesView()
                }
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}
