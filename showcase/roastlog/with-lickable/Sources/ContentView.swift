import SwiftUI

enum AppTab: Hashable {
    case journal
    case timer
}

struct ContentView: View {
    @Environment(BrewTimerModel.self) private var timerModel
    @State private var selectedTab: AppTab = .journal

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Brews", systemImage: "cup.and.saucer", value: AppTab.journal) {
                BrewJournalView { brew in
                    timerModel.loadBrew(brew)
                    selectedTab = .timer
                }
            }

            Tab("Timer", systemImage: "timer", value: AppTab.timer) {
                BrewTimerView()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}
