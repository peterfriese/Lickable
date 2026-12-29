import SwiftUI

@main
struct RoastLogApp: App {
    @State private var store = BrewStore()
    @State private var timerModel = BrewTimerModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(timerModel)
        }
    }
}
