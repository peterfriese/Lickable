import SwiftUI

struct ContentView: View {
    @State private var store = SpindleStore()
    @State private var showingAddRecord = false
    @State private var showingNowSpinningSheet = false

    var body: some View {
        LibraryView(
            store: store,
            showingAddRecord: $showingAddRecord
        )
        .safeAreaBar(edge: .bottom) {
            NowSpinningBar(store: store) {
                showingNowSpinningSheet = true
            }
        }
        .sheet(isPresented: $showingAddRecord) {
            AddRecordSheet(store: store)
        }
        .sheet(isPresented: $showingNowSpinningSheet) {
            NowSpinningSheet(store: store)
        }
    }
}
