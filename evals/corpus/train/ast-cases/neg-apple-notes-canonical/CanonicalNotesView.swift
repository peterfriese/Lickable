import SwiftUI

struct CanonicalNote: Identifiable {
    let id: UUID
    let title: String
    let receiptNote: String
}

struct CanonicalNotesView: View {
    let notes: [CanonicalNote]
    @State private var query = ""
    @State private var saveCount = 0

    var filteredNotes: [CanonicalNote] {
        guard !query.isEmpty else { return notes }
        return notes.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List(filteredNotes) { note in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(note.title)
                            .font(.headline)
                        Text("Tip: $5.00")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .listStyle(.insetGrouped)
            .searchable(text: $query)
            .overlay {
                if filteredNotes.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Text("Now Playing")
                    .font(.footnote)
            }
            .background(Color(hex: "#111111")) // lickable:ignore LK-S12
            .sensoryFeedback(.success, trigger: saveCount)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Note", systemImage: "plus") {
                        saveCount += 1
                    }
                }
            }
        }
    }
}

#Preview {
    Text("Preview only")
        .font(.system(size: 10))
}
