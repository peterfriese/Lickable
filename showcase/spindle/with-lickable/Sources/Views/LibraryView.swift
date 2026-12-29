import SwiftUI

struct LibraryView: View {
    @Bindable var store: LibraryStore
    let onAddRecord: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let gridColumns: [GridItem] = [
        GridItem(.adaptive(minimum: 158, maximum: 220), spacing: 16)
    ]

    var body: some View {
        let records = store.filteredRecords

        Group {
            if store.viewMode == .grid {
                gridContent(records: records)
            } else {
                listContent(records: records)
            }
        }
        .navigationTitle("Spindle")
        .navigationSubtitle("\(store.records.count) Records")
        .searchable(
            text: $store.searchText,
            placement: .navigationBarDrawer(displayMode: .automatic),
            prompt: "Albums, artists, labels, or genres"
        )
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(reduceMotion ? .default : .snappy) {
                        store.viewMode = store.viewMode == .grid ? .list : .grid
                    }
                } label: {
                    Label(
                        store.viewMode == .grid ? "List View" : "Grid View",
                        systemImage: store.viewMode == .grid ? "list.bullet" : "square.grid.2x2"
                    )
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onAddRecord) {
                    Label("Add Record", systemImage: "plus")
                }
            }
        }
    }

    @ViewBuilder
    private func gridContent(records: [VinylRecord]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                CrateFilterBar(selectedCrate: $store.selectedCrate)

                if records.isEmpty {
                    emptyStateView
                        .padding(.top, 48)
                } else {
                    LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 22) {
                        ForEach(records) { record in
                            NavigationLink(value: record.id) {
                                RecordGridTile(
                                    record: record,
                                    isNowSpinning: store.nowSpinningRecordID == record.id
                                )
                            }
                            .buttonStyle(.plain)
                            .contentShape(.rect(cornerRadius: 12))
                            .contextMenu {
                                recordContextActions(for: record)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
            }
            .padding(.top, 8)
        }
        .background(Color(.systemBackground))
    }

    @ViewBuilder
    private func listContent(records: [VinylRecord]) -> some View {
        List {
            Section {
                CrateFilterBar(selectedCrate: $store.selectedCrate)
                    .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 8, trailing: 0))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }

            if records.isEmpty {
                Section {
                    emptyStateView
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            } else {
                Section {
                    ForEach(records) { record in
                        NavigationLink(value: record.id) {
                            RecordListRow(
                                record: record,
                                isNowSpinning: store.nowSpinningRecordID == record.id
                            )
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                            Button {
                                store.toggleFavorite(recordID: record.id)
                            } label: {
                                Label(
                                    record.isFavorite ? "Unfavorite" : "Favorite",
                                    systemImage: record.isFavorite ? "heart.slash" : "heart"
                                )
                            }
                            .tint(.accentColor)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button {
                                store.addToQueue(record)
                            } label: {
                                Label("Queue", systemImage: "text.badge.plus")
                            }
                            .tint(.secondary)

                            Button {
                                store.playNow(record)
                            } label: {
                                Label("Play", systemImage: "play.fill")
                            }
                            .tint(.accentColor)
                        }
                        .contextMenu {
                            recordContextActions(for: record)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
    }

    @ViewBuilder
    private func recordContextActions(for record: VinylRecord) -> some View {
        Button {
            store.playNow(record)
        } label: {
            Label("Play Now", systemImage: "play.fill")
        }

        Button {
            store.addToQueue(record)
        } label: {
            Label("Add to Queue", systemImage: "text.badge.plus")
        }

        Button {
            store.toggleFavorite(recordID: record.id)
        } label: {
            Label(
                record.isFavorite ? "Remove from Favorites" : "Mark as Favorite",
                systemImage: record.isFavorite ? "heart.slash" : "heart"
            )
        }
    }

    @ViewBuilder
    private var emptyStateView: some View {
        if !store.searchText.isEmpty {
            ContentUnavailableView.search(text: store.searchText)
        } else if store.selectedCrate != .all {
            ContentUnavailableView {
                Label("No Records in \(store.selectedCrate.displayName)", systemImage: store.selectedCrate.symbolName)
            } description: {
                Text("Records assigned to this crate will appear here.")
            } actions: {
                Button("Show All Records") {
                    store.selectedCrate = .all
                }
                .buttonStyle(.borderedProminent)
            }
        } else {
            ContentUnavailableView {
                Label("Your Shelf Is Empty", systemImage: "opticaldisc")
            } description: {
                Text("Catalog your first vinyl pressing to start building your crates.")
            } actions: {
                Button("Add Record", action: onAddRecord)
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

private struct CrateFilterBar: View {
    @Binding var selectedCrate: Crate
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(Crate.allCases) { crate in
                    let isSelected = selectedCrate == crate
                    Button {
                        withAnimation(reduceMotion ? .default : .snappy) {
                            selectedCrate = crate
                        }
                    } label: {
                        Text(crate.displayName)
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .tint(isSelected ? .accentColor : .secondary)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
                    .frame(minHeight: 44)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
    }
}

private struct RecordGridTile: View {
    let record: VinylRecord
    let isNowSpinning: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VinylSleeveArtwork(record: record, cornerRadius: 10)
                .shadow(color: .black.opacity(0.12), radius: 6, x: 0, y: 3)

            VStack(alignment: .leading, spacing: 3) {
                Text(record.title)
                    .font(.subheadline.weight(.semibold))
                    .fontDesign(.serif)
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                HStack(spacing: 4) {
                    Text(record.artist)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1...2)

                    Spacer(minLength: 4)

                    if record.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.caption)
                            .foregroundStyle(.tint)
                            .accessibilityHidden(true)
                    }
                }

                HStack(spacing: 6) {
                    Text(String(record.year))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.tertiary)

                    if isNowSpinning {
                        Label("Spinning", systemImage: "waveform")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.tint)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }

    private var accessibilitySummary: String {
        var parts = [record.title, record.artist, String(record.year), record.crate.displayName]
        if record.isFavorite {
            parts.append("Favorite")
        }
        if isNowSpinning {
            parts.append("Now spinning")
        }
        return parts.joined(separator: ", ")
    }
}

private struct RecordListRow: View {
    let record: VinylRecord
    let isNowSpinning: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VinylSleeveArtwork(record: record, cornerRadius: 8, showTypography: false)
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(record.title)
                        .font(.headline)
                        .fontDesign(.serif)
                        .foregroundStyle(.primary)
                        .lineLimit(2)

                    Spacer(minLength: 4)

                    if record.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.caption)
                            .foregroundStyle(.tint)
                            .accessibilityLabel("Favorite")
                    }
                }

                Text("\(record.artist) · \(String(record.year)) · \(record.label)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text("\(record.pressingInfo) · \(record.spinCountLabel)")
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.tertiary)

                    if isNowSpinning {
                        Image(systemName: "waveform")
                            .font(.caption)
                            .foregroundStyle(.tint)
                            .accessibilityLabel("Now spinning")
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
