import SwiftUI

struct FlawedAccessibilityView: View {
    @State private var expanded = false

    var body: some View {
        VStack {
            Button(action: { expanded.toggle() }) {
                Image(systemName: "star")
            }
            .buttonStyle(.plain)
            .frame(width: 28, height: 28)

            AsyncImage(url: URL(string: "https://example.com/cover.jpg"))

            HStack {
                Image(systemName: "doc")
                Text("Quarterly Report")
                    .lineLimit(1)
                    .accessibilityLabel("Quarterly Report button")
                Text("Updated today")
                Text("42 pages")
            }
            .onTapGesture {
                withAnimation(.spring(duration: 0.4)) {
                    expanded.toggle()
                }
            }
            .offset(y: expanded ? 12 : 0)
        }
    }
}
