import SwiftUI

struct ContentView: View {
    @Environment(BrewStore.self) private var store

    var body: some View {
        @Bindable var store = store

        TabView(selection: $store.selectedTab) {
            Tab("Journal", systemImage: "cup.and.saucer.fill", value: AppTab.journal) {
                JournalView()
            }

            Tab("Timer", systemImage: "timer", value: AppTab.timer) {
                BrewTimerView()
            }
        }
        .tint(RoastTheme.accent)
    }
}
