import SwiftUI

struct FlawedEditorSheet: View {
    @State private var title = ""
    @State private var showConfirm = false

    var body: some View {
        Form {
            TextField("Title", text: $title)
            Button("Delete") {
                showConfirm = true
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button("Save Changes") {}
                .buttonStyle(.borderedProminent)
        }
        .toolbar {
            ToolbarItemGroup(
                placement: .keyboard
            ) {
                Spacer()
                Button("Done") {}
            }
        }
        .confirmationDialog("Are you sure?", isPresented: $showConfirm) {
            Button("OK") {}
            Button("Delete Entry") {}
        }
    }
}
