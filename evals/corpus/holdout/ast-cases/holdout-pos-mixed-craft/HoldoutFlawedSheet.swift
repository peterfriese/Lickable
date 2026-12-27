import SwiftUI

struct HoldoutFlawedSheet: View {
    @State private var note = ""

    var body: some View {
        List {
            Text("Saved Item")
                .glassEffect()
            Text("Tip: Pull down to refresh — Got it")
            Button(action: {}) {
                Image(systemName: "bookmark")
            }
            .frame(width: 30, height: 30)
            TextField("Note", text: $note)
        }
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom) {
            Button("Save") {}
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("Done") {}
            }
        }
    }
}
