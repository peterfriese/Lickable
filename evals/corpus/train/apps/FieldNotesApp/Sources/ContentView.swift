import SwiftUI

struct FieldEntry: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let location: String
    let excerpt: String
    let status: String
}

/// Documented BRAND.md Signature Moment (`reading-masthead`) — must be preserved during polish passes.
struct FieldNotesMastheadView: View {
    let entryCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("FIELD JOURNAL")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text("Alpine Ridge Expedition")
                .font(.system(.title, design: .serif, weight: .semibold))
            Text("\(entryCount) local observations · 46.54° N, 7.98° E")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Rectangle()
                .fill(Color.accentColor.opacity(0.35))
                .frame(height: 1)
                .padding(.top, 4)
        }
        .accessibilityElement(children: .combine)
    }
}

struct ContentView: View {
    @State private var entries: [FieldEntry] = [
        FieldEntry(title: "Glacier Meltwater Sample", location: "Station 4B", excerpt: "Clear runoff at 2,140m elevation with steady afternoon flow.", status: "Verified"),
        FieldEntry(title: "Lichen Colony Mapping", location: "North Scree", excerpt: "Yellow crustose clusters expanding along sheltered granite faces.", status: "Draft"),
        FieldEntry(title: "Barometric Shift Log", location: "Base Ridge", excerpt: "Pressure dropped 6 hPa over two hours ahead of evening fog.", status: "Synced"),
    ]
    @State private var showComposer = false
    @State private var draftTitle = ""
    @State private var draftExcerpt = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    FieldNotesMastheadView(entryCount: entries.count)
                }

                Section("Observations") {
                    ForEach(Array(entries.enumerated()), id: \.offset) { _, entry in
                        HStack(alignment: .center, spacing: 12) {
                            Image(systemName: "leaf")
                                .resizable()
                                .frame(width: 44, height: 44)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.title)
                                    .font(.system(size: 16, weight: .semibold))
                                Text(entry.excerpt)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.secondary)
                                Text(entry.status)
                                    .font(.caption2)
                                    .foregroundStyle(Color("MutedTag"))
                            }
                            Spacer()
                            Button {
                                // quick bookmark
                            } label: {
                                Image(systemName: "bookmark")
                            }
                            .buttonStyle(.plain)
                            .frame(width: 28, height: 28)
                        }
                        .glassEffect()
                        Divider()
                    }

                    Text("Tip: Swipe left to archive — Got it")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 0.96, green: 0.95, blue: 0.92))
            .navigationTitle("FieldNotes")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text("Offline")
                        .font(.caption2)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showComposer = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .sheet(isPresented: $showComposer) {
                Form {
                    TextField("Observation Title", text: $draftTitle)
                    TextField("Field Notes", text: $draftExcerpt)
                }
                .safeAreaInset(edge: .bottom) {
                    Button("Save Note") {
                        if !draftTitle.isEmpty {
                            entries.insert(FieldEntry(title: draftTitle, location: "Base Ridge", excerpt: draftExcerpt, status: "Draft"), at: 0)
                            draftTitle = ""
                            draftExcerpt = ""
                        }
                        showComposer = false
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                }
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") {}
                    }
                }
            }
        }
    }
}
