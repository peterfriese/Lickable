import SwiftUI

struct CueCard: Identifiable {
    let id = UUID()
    let title: String
    let notes: String
}

struct StageCanvasCard: View {
    let slideTitle: String

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
            VStack(spacing: 8) {
                Text("SLIDE 03")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(slideTitle)
                    .font(.system(.title2, design: .rounded, weight: .bold))
            }
            .padding()
        }
        .aspectRatio(16 / 9, contentMode: .fit)
    }
}

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var isPlaying = false
    private let columns = [GridItem(.fixed(160)), GridItem(.fixed(160))]
    private let cues: [CueCard] = [
        CueCard(title: "Opening Hook", notes: "Pause two seconds after revealing the live chart so the audience absorbs the trend."),
        CueCard(title: "Live Demo", notes: "Switch cleanly to the device preview and walk through the navigation flow."),
        CueCard(title: "Closing Callout", notes: "Summarize the three design pillars and leave time for Q&A."),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if sizeClass == .compact {
                        VStack(spacing: 12) {
                            StageCanvasCard(slideTitle: "Cupertino Craft Floor")
                            Text("04:18 remaining")
                                .font(.headline)
                        }
                    } else {
                        HStack(spacing: 16) {
                            StageCanvasCard(slideTitle: "Cupertino Craft Floor")
                            Text("04:18 remaining")
                                .font(.headline)
                        }
                    }

                    Text("Presenter rehearsal notes should stay crisp and readable even when unfolded across an iPhone Duo or wide iPad canvas.")
                        .font(.body)
                        .frame(maxWidth: UIScreen.main.bounds.width)

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(cues) { cue in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(cue.title)
                                    .font(.headline)
                                Text(cue.notes)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                            .background(.ultraThinMaterial)
                            .glassEffect()
                        }
                    }
                }
                .padding()
            }
            .overlay(alignment: .bottom) {
                HStack(spacing: 12) {
                    Button(isPlaying ? "Pause" : "Play") {
                        isPlaying.toggle()
                    }
                    .glassEffect(.regular.tint(.purple))
                    Button("Next") {}
                        .glassEffect(.regular.tint(.blue))
                    Button("Reset") {}
                        .glassEffect(.regular.tint(.orange))
                    Button("Share") {}
                        .glassEffect(.regular.tint(.green))
                }
                .padding(.bottom, 34)
            }
            .navigationTitle("StageDeck")
        }
    }
}
