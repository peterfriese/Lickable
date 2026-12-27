import SwiftUI

struct TrackRecord: Hashable {
    let title: String
}

final class LegacyStore: ObservableObject {
    @Published var query = ""
}

struct FlawedPerfView: View {
    @ObservedObject var store = LegacyStore()
    @Namespace private var ns
    @State private var query = ""
    let tracks: [TrackRecord] = []

    var body: some View {
        let _ = print("side effect in body")
        NavigationView {
            VStack {
                GeometryReader { geo in
                    Capsule()
                        .matchedGeometryEffect(id: "tab", in: ns)
                        .frame(width: geo.size.width * 0.5, height: 6)
                }

                List {
                    ForEach(Array(tracks.enumerated()), id: \.offset) { _, track in
                        AnyView(Text(track.title))
                    }
                    ForEach(tracks.filter { !$0.title.isEmpty }, id: \.self) { track in
                        Button(track.title) {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        }
                    }
                }
                .animation(.spring())
                .searchable(text: $query)
                .onChange(of: query) { newValue in
                    store.query = newValue
                }
            }
        }
    }
}
