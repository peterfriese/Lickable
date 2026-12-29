import SwiftUI

struct ContentView: View {
    @State private var store = LibraryStore()
    @State private var navigationPath: [UUID] = []
    @State private var isShowingNowSpinning = false
    @State private var isShowingAddRecord = false

    var body: some View {
        NavigationStack(path: $navigationPath) {
            LibraryView(store: store) {
                isShowingAddRecord = true
            }
            .navigationDestination(for: UUID.self) { recordID in
                AlbumDetailView(recordID: recordID, store: store)
            }
        }
        .safeAreaBar(edge: .bottom) {
            NowSpinningBar(store: store) {
                isShowingNowSpinning = true
            }
        }
        .sheet(isPresented: $isShowingNowSpinning) {
            NowSpinningSheet(store: store)
        }
        .sheet(isPresented: $isShowingAddRecord) {
            AddRecordSheet(store: store)
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: store.playbackFeedbackCount)
        .sensoryFeedback(.success, trigger: store.queueFeedbackCount)
        .sensoryFeedback(.selection, trigger: store.favoriteFeedbackCount)
    }
}
