import SwiftUI

struct FlawedRestraintDuoView: View {
    var body: some View {
        HStack {
            VStack {
                Text("Sidebar")
            }
            .frame(width: 320)

            ScrollView {
                Text("Long editorial article prose that stretches wall-to-wall across an unfolded display without readable line length constraints.")
                    .font(.body)
                Text("Tip: Swipe left to archive — Got it")
            }
        }
        .toolbar {
            ToolbarItem {
                Text("Offline")
            }
        }
    }
}
