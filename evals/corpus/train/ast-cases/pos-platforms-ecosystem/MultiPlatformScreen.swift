import SwiftUI

struct MultiPlatformDemoApp: App {
    var body: some Scene {
        WindowGroup {
            MultiPlatformScreen()
        }
    }
}

struct MultiPlatformScreen: View {
    var body: some View {
        VStack {
            HStack {
                Text("A")
                Text("B")
                Text("C")
                Text("D")
            }
            Text("Tiny")
                .font(.caption2)
            Button("Play") {}
        }
        .background(Color.white)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Text("Controls")
        }
    }
}
