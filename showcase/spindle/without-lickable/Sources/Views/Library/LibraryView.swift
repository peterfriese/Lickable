import SwiftUI

struct LibraryView: View {
    @Bindable var store: SpindleStore
    @Binding var showingAddRecord: Bool

    @State private var navigationPath: [UUID] = []

    private let gridColumns = [
        GridItem(.adaptive(minimum: 158, maximum: 220), spacing: 16, alignment: .top)
    ]

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    crateFilterStrip
                    collectionHeaderBar

                    if store.filteredRecords.isEmpty {
                        emptyStateView
                    } else if store.libraryLayout == .grid {
                        recordGrid
                    } else {
                        recordList
                    }
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Spindle")
            .navigationBarTitleDisplayMode(.large)
            .searchable(
                text: $store.searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Albums, artists, labels, or genres"
            )
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(.snappy(duration: 0.28)) {
                            store.libraryLayout = store.libraryLayout == .grid ? .list : .grid
                        }
                    } label: {
                        Image(systemName: store.libraryLayout == .grid ? "list.bullet" : "square.grid.2x2")
                    }
                    .accessibilityLabel(store.libraryLayout == .grid ? "Switch to List View" : "Switch to Grid View")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddRecord = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add Record")
                }
            }
            .navigationDestination(for: UUID.self) { recordID in
                if let record = store.record(for: recordID) {
                    AlbumDetailView(store: store, record: record)
                } else {
                    ContentUnavailableView(
                        "Record Removed",
                        systemImage: "opticaldisc",
                        description: Text("This record is no longer in your collection.")
                    )
                }
            }
        }
    }

    // MARK: - Crate Filter Strip

    private var crateFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(CrateFilter.allFilters) { filter in
                    CrateFilterChip(
                        filter: filter,
                        count: store.count(for: filter),
                        isSelected: store.selectedFilter == filter
                    ) {
                        withAnimation(.snappy(duration: 0.25)) {
                            store.selectedFilter = filter
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
    }

    // MARK: - Collection Summary

    private var collectionHeaderBar: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(summaryTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Spacer()

            Text("\(store.totalSpins) spins")
                .font(.caption.monospacedDigit().weight(.medium))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
    }

    private var summaryTitle: String {
        let count = store.filteredRecords.count
        let noun = count == 1 ? "record" : "records"
        if store.selectedFilter == .all && store.searchText.isEmpty {
            return "\(count) \(noun) in crate"
        }
        return "\(count) \(noun) · \(store.selectedFilter.title)"
    }

    // MARK: - Grid Layout

    private var recordGrid: some View {
        LazyVGrid(columns: gridColumns, spacing: 20) {
            ForEach(store.filteredRecords) { record in
                NavigationLink(value: record.id) {
                    RecordGridCard(
                        record: record,
                        isSpinning: store.isSpinning(record),
                        isPlaying: store.isSpinning(record) && store.isPlaying
                    )
                }
                .buttonStyle(.plain)
                .contextMenu {
                    recordContextMenu(for: record)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - List Layout

    private var recordList: some View {
        LazyVStack(spacing: 10) {
            ForEach(store.filteredRecords) { record in
                NavigationLink(value: record.id) {
                    RecordListRow(
                        record: record,
                        isSpinning: store.isSpinning(record),
                        isPlaying: store.isSpinning(record) && store.isPlaying
                    )
                }
                .buttonStyle(.plain)
                .contextMenu {
                    recordContextMenu(for: record)
                }
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Context Menu

    @ViewBuilder
    private func recordContextMenu(for record: VinylRecord) -> some View {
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
            store.toggleFavorite(for: record.id)
        } label: {
            Label(
                record.isFavorite ? "Remove from Favorites" : "Add to Favorites",
                systemImage: record.isFavorite ? "heart.slash" : "heart"
            )
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label(
                store.records.isEmpty ? "Your Crate Is Empty" : "No Matching Records",
                systemImage: store.records.isEmpty ? "opticaldisc" : "magnifyingglass"
            )
        } description: {
            if store.records.isEmpty {
                Text("Catalog your first vinyl pressing to start spinning.")
            } else {
                Text("No records match your current crate filter or search query.")
            }
        } actions: {
            if store.records.isEmpty {
                Button("Add Record") {
                    showingAddRecord = true
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button("Reset Filters") {
                    withAnimation {
                        store.searchText = ""
                        store.selectedFilter = .all
                    }
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
    }
}

// MARK: - Crate Filter Chip

private struct CrateFilterChip: View {
    let filter: CrateFilter
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: filter.symbolName)
                    .font(.caption.weight(.semibold))
                Text(filter.title)
                    .font(.subheadline.weight(.medium))
                Text("\(count)")
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(isSelected ? AnyShapeStyle(.white.opacity(0.85)) : AnyShapeStyle(.secondary))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 8)
            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .background(
                isSelected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Color(.secondarySystemGroupedBackground)),
                in: Capsule()
            )
            .overlay {
                Capsule()
                    .strokeBorder(
                        isSelected ? Color.clear : Color.primary.opacity(0.08),
                        lineWidth: 0.75
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Grid Card

private struct RecordGridCard: View {
    let record: VinylRecord
    let isSpinning: Bool
    let isPlaying: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ZStack(alignment: .topTrailing) {
                AlbumArtworkView(record: record, cornerRadius: 12)
                    .shadow(color: .black.opacity(0.14), radius: 8, x: 0, y: 4)

                HStack(spacing: 5) {
                    if isSpinning {
                        HStack(spacing: 3) {
                            Image(systemName: isPlaying ? "waveform" : "opticaldisc")
                                .font(.caption2.weight(.bold))
                                .symbolEffect(.variableColor.iterative, isActive: isPlaying)
                            Text(isPlaying ? "SPINNING" : "LOADED")
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(.black.opacity(0.72), in: Capsule())
                    }

                    if record.isFavorite {
                        Image(systemName: "heart.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(6)
                            .background(.black.opacity(0.55), in: Circle())
                    }
                }
                .padding(8)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(record.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(record.artist)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Text(String(record.year))
                    Text("·")
                    Text(record.pressingInfo)
                        .lineLimit(1)
                }
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.tertiary)
                .padding(.top, 1)
            }
        }
    }
}

// MARK: - List Row

private struct RecordListRow: View {
    let record: VinylRecord
    let isSpinning: Bool
    let isPlaying: Bool

    var body: some View {
        HStack(spacing: 14) {
            AlbumArtworkView(record: record, cornerRadius: 8)
                .frame(width: 60, height: 60)
                .shadow(color: .black.opacity(0.1), radius: 3, x: 0, y: 2)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(record.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if isSpinning {
                        Image(systemName: isPlaying ? "waveform" : "opticaldisc")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Color.accentColor)
                            .symbolEffect(.variableColor.iterative, isActive: isPlaying)
                    }
                }

                Text("\(record.artist) · \(String(record.year))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(record.label)
                    Text("·")
                    Text(record.pressingInfo)
                }
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 5) {
                if record.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                }
                Text("\(record.spinCount) spins")
                    .font(.caption2.monospacedDigit().weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.quaternary)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
