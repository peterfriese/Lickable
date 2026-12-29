import SwiftUI

@main
struct RoastLogApp: App {
    @State private var store = BrewStore()
    @State private var timer = BrewTimerModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(timer)
        }
    }
}
