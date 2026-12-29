import SwiftUI

@main
struct TapeNoteApp: App {
    @State private var store = RecordingStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
        }
    }
}
