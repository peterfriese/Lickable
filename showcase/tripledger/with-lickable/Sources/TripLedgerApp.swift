import SwiftUI

@main
struct TripLedgerApp: App {
    @State private var store = TripStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}
