import SwiftUI

struct CanonicalGlassWorkspace: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var draftTitle = ""
    @State private var isPresented = false

    private let columns = [GridItem(.adaptive(minimum: 180), spacing: 16)]

    var body: some View {
        let layout = horizontalSizeClass == .compact
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(spacing: 16))

        NavigationStack {
            ScrollView {
                layout {
                    Text("Studio")
                        .font(.title2)
                    Text("04:12")
                        .font(.headline)
                        .monospacedDigit()
                }

                LazyVGrid(columns: columns, spacing: 16) {
                    Text("Grid Item")
                        .font(.body)
                }
            }
            .overlay(alignment: .bottom) {
                GlassEffectContainer {
                    HStack(spacing: 12) {
                        Button("Play", systemImage: "play") {}
                            .glassEffect()
                        Button("Share", systemImage: "square.and.arrow.up") {}
                            .glassEffect()
                    }
                }
            }
            .sheet(isPresented: $isPresented) {
                NavigationStack {
                    Form {
                        TextField("Title", text: $draftTitle)
                    }
                    .navigationTitle("New Entry")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { isPresented = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") { isPresented = false }
                        }
                    }
                }
                .interactiveDismissDisabled(!draftTitle.isEmpty)
            }
            .animation(reduceMotion ? nil : .snappy, value: isPresented)
        }
    }
}
