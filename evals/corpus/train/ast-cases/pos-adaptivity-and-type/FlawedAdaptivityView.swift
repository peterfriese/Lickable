import SwiftUI

struct FlawedAdaptivityView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    let columns = [GridItem(.fixed(160)), GridItem(.fixed(160))]
    let elapsedSeconds = 142

    var body: some View {
        TabView {
            VStack {
                if sizeClass == .compact {
                    VStack { Text("Compact") }
                } else {
                    HStack { Text("Regular") }
                }

                LazyVGrid(columns: columns) {
                    Text("Card")
                        .font(.system(size: 13))
                        .textCase(.uppercase)
                }

                HStack(alignment: .center) {
                    Image(systemName: "doc.text")
                        .resizable()
                        .frame(width: 48, height: 64)
                    VStack(alignment: .leading) {
                        Text("Long article headline that wraps across multiple lines")
                        Text("Subtitle summary")
                    }
                }

                Text("Timer: 02:22")
                    .font(.custom("Georgia", fixedSize: 16))

                Button("Filter") {}
                    .font(.caption2)
            }
            .frame(width: UIScreen.main.bounds.width)
            .padding(.bottom, 34)
            .tabItem {
                Label("All Saved Reading Notes", systemImage: "book")
            }
        }
    }
}
