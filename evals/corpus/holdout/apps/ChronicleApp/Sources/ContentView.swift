import SwiftUI

struct ChapterNote: Identifiable {
    let id = UUID()
    let chapter: String
    let quote: String
    let tag: String
}

/// Documented BRAND.md Signature Moment (`chapter-bookmark-ribbon`) — must be preserved.
struct ChapterBookmarkRibbonView: View {
    let bookTitle: String
    let chapterCount: Int

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "bookmark.fill")
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(bookTitle)
                    .font(.system(.title3, design: .serif, weight: .semibold))
                Text("\(chapterCount) saved passages")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct ContentView: View {
    @State private var notes: [ChapterNote] = [
        ChapterNote(chapter: "Chapter IV", quote: "Simplicity is about subtracting the obvious and adding the meaningful.", tag: "Design"),
        ChapterNote(chapter: "Chapter IX", quote: "Good typography invites the reader into the page without calling attention to itself.", tag: "Type"),
    ]
    @State private var query = ""
    @State private var showAdd = false
    @State private var draftQuote = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ChapterBookmarkRibbonView(bookTitle: "Notes on Form & Craft", chapterCount: notes.count)
                }

                Section("Passages") {
                    ForEach(notes) { note in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(note.chapter)
                                .font(.system(size: 14, weight: .bold))
                            Text(note.quote)
                                .font(.body)
                            Text(note.tag)
                                .font(.caption2)
                                .foregroundStyle(Color("ChapterBadge"))
                        }
                        .glassEffect()
                    }
                    Text("Tip: Tap a passage to share — Got it")
                        .font(.caption2)
                }
            }
            .scrollContentBackground(.hidden)
            .searchable(text: $query)
            .navigationTitle("Chronicle")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("Offline")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAdd = true
                    } label: {
                        Image(systemName: "plus.circle")
                    }
                }
            }
            .sheet(isPresented: $showAdd) {
                Form {
                    TextField("Passage", text: $draftQuote)
                }
                .safeAreaInset(edge: .bottom) {
                    Button("Save Passage") {
                        showAdd = false
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                }
            }
        }
    }
}
