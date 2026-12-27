import SwiftUI

struct FlawedGlassView: View {
    var body: some View {
        VStack {
            List {
                Text("Row Item")
                    .glassEffect()
            }

            HStack {
                Button("Play") {}
                    .glassEffect(.regular.tint(.blue))
                Button("Share") {}
                    .glassEffect(.regular.tint(.orange))
                Button("Save") {}
                    .glassEffect(.regular.tint(.purple))
                Button("More") {}
                    .glassEffect(.regular.tint(.green))
            }

            Text("Stacked blur")
                .background(.ultraThinMaterial)
                .glassEffect()
        }
        .toolbar {
            ToolbarItem {
                Button(action: {}) {
                    Image(systemName: "plus.circle.fill")
                }
            }
        }
    }
}

struct LegacyGlassAnim: Animatable {
    var animatableData: AnimatablePair<CGFloat, CGFloat>
}
