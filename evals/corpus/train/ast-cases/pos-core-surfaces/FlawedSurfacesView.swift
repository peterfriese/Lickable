import SwiftUI

struct FlawedSurfacesView: View {
    let items = ["Alpha", "Beta", "Gamma"]

    var body: some View {
        VStack {
            List {
                ForEach(items, id: \.self) { item in
                    Text(item)
                    Divider()
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(hex: "#F5F2EB"))

            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(items, id: \.self) { item in
                        VStack(alignment: .leading) {
                            Text(item)
                        }
                        .padding()
                        .background(Color.white)
                        .cornerRadius(12)
                    }
                }
            }

            Button {
                // custom Apple auth
            } label: {
                Label("Sign in with Apple", systemImage: "applelogo")
            }
        }
    }
}
