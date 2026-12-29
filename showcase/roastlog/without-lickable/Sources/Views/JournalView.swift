import SwiftUI

enum MethodFilter: Hashable, Identifiable {
    case all
    case method(BrewMethod)

    var id: String {
        switch self {
        case .all: return "all"
        case .method(let m): return m.rawValue
        }
    }

    var title: String {
        switch self {
        case .all: return "All"
        case .method(let m): return m.rawValue
        }
    }

    var symbolName: String? {
        switch self {
        case .all: return nil
        case .method(let m): return m.symbolName
        }
    }

    static var allOptions: [MethodFilter] {
        [.all] + BrewMethod.allCases.map { .method($0) }
    }
}

struct JournalView: View {
    @Environment(BrewStore.self) private var store

    @State private var searchText = ""
    @State private var selectedFilter: MethodFilter = .all
    @State private var showFavoritesOnly = false
    @State private var showingLogBrewSheet = false
    @State private var brewPendingDeletion: Brew?
    @State private var favoriteFeedbackTrigger = 0

    private var filteredBrews: [Brew] {
        store.brews.filter { brew in
            if showFavoritesOnly && !brew.isFavorite {
                return false
            }

            if case .method(let method) = selectedFilter, brew.method != method {
                return false
            }

            let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                return true
            }

            return brew.coffeeName.localizedCaseInsensitiveContains(trimmed)
                || brew.roaster.localizedCaseInsensitiveContains(trimmed)
                || brew.tastingNotes.localizedCaseInsensitiveContains(trimmed)
                || brew.origin.localizedCaseInsensitiveContains(trimmed)
        }
    }

    private var hasActiveFilters: Bool {
        selectedFilter != .all || showFavoritesOnly || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                // Compact Summary & Filters Header
                Section {
                    summaryCard
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 8, trailing: 0))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)

                    filterStrip
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 4, trailing: 0))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                // Brew Entries
                if filteredBrews.isEmpty {
                    Section {
                        emptyStateView
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                } else {
                    Section {
                        ForEach(filteredBrews) { brew in
                            NavigationLink(value: brew.id) {
                                BrewRowView(
                                    brew: brew,
                                    onToggleFavorite: {
                                        withAnimation(.snappy(duration: 0.2)) {
                                            store.toggleFavorite(id: brew.id)
                                            favoriteFeedbackTrigger += 1
                                        }
                                    }
                                )
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    brewPendingDeletion = brew
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        store.toggleFavorite(id: brew.id)
                                        favoriteFeedbackTrigger += 1
                                    }
                                } label: {
                                    Label(
                                        brew.isFavorite ? "Unfavorite" : "Favorite",
                                        systemImage: brew.isFavorite ? "heart.slash.fill" : "heart.fill"
                                    )
                                }
                                .tint(RoastTheme.favoriteRed)
                            }
                            .contextMenu {
                                Button {
                                    store.toggleFavorite(id: brew.id)
                                    favoriteFeedbackTrigger += 1
                                } label: {
                                    Label(
                                        brew.isFavorite ? "Remove Favorite" : "Add to Favorites",
                                        systemImage: brew.isFavorite ? "heart.slash" : "heart"
                                    )
                                }

                                Button(role: .destructive) {
                                    brewPendingDeletion = brew
                                } label: {
                                    Label("Delete Brew", systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text(sectionHeaderTitle)
                            Spacer()
                            if hasActiveFilters {
                                Text("\(filteredBrews.count) shown")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("RoastLog")
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search coffee, roaster, or notes"
            )
            .navigationDestination(for: UUID.self) { brewID in
                BrewDetailView(brewID: brewID)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        withAnimation(.snappy(duration: 0.25)) {
                            showFavoritesOnly.toggle()
                        }
                    } label: {
                        Image(systemName: showFavoritesOnly ? "heart.fill" : "heart")
                            .foregroundStyle(showFavoritesOnly ? RoastTheme.favoriteRed : .primary)
                    }
                    .accessibilityLabel(showFavoritesOnly ? "Show All Brews" : "Show Favorites Only")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingLogBrewSheet = true
                    } label: {
                        Label("Log Brew", systemImage: "plus")
                    }
                    .accessibilityLabel("Log New Brew")
                }
            }
            .sheet(isPresented: $showingLogBrewSheet) {
                LogBrewSheet()
            }
            .confirmationDialog(
                "Delete Brew?",
                isPresented: Binding(
                    get: { brewPendingDeletion != nil },
                    set: { isPresented in
                        if !isPresented { brewPendingDeletion = nil }
                    }
                ),
                titleVisibility: .visible,
                presenting: brewPendingDeletion
            ) { brew in
                Button("Delete \"\(brew.coffeeName)\"", role: .destructive) {
                    withAnimation {
                        store.deleteBrew(brew)
                    }
                    brewPendingDeletion = nil
                }
                Button("Cancel", role: .cancel) {
                    brewPendingDeletion = nil
                }
            } message: { brew in
                Text("This will permanently remove \(brew.coffeeName) (\(brew.roaster)) from your brew journal.")
            }
            .sensoryFeedback(.selection, trigger: favoriteFeedbackTrigger)
        }
    }

    private var sectionHeaderTitle: String {
        if showFavoritesOnly {
            return "Favorite Brews"
        }
        if case .method(let method) = selectedFilter {
            return "\(method.rawValue) Brews"
        }
        return "Recent Brews"
    }

    // MARK: - Compact Summary Strip

    private var summaryCard: some View {
        HStack(spacing: 0) {
            summaryItem(
                value: "\(store.totalBrewCount)",
                label: store.totalBrewCount == 1 ? "Brew" : "Brews",
                icon: "cup.and.saucer.fill",
                tint: RoastTheme.accent
            )

            Divider()
                .frame(height: 30)

            summaryItem(
                value: store.totalBrewCount > 0 ? String(format: "%.1f", store.averageRating) : "—",
                label: "Avg Rating",
                icon: "star.fill",
                tint: RoastTheme.starGold
            )

            Divider()
                .frame(height: 30)

            summaryItem(
                value: "\(store.favoriteCount)",
                label: "Favorites",
                icon: "heart.fill",
                tint: RoastTheme.favoriteRed
            )
        }
        .padding(.vertical, 12)
        .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func summaryItem(value: String, label: String, icon: String, tint: Color) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint)
                Text(value)
                    .font(.headline.weight(.bold))
                    .monospacedDigit()
            }
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Method Filter Pills

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(MethodFilter.allOptions) { option in
                    let isSelected = selectedFilter == option
                    let pillTint: Color = {
                        switch option {
                        case .all: return RoastTheme.accent
                        case .method(let m): return RoastTheme.color(for: m)
                        }
                    }()

                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedFilter = option
                        }
                    } label: {
                        HStack(spacing: 5) {
                            if let symbol = option.symbolName {
                                Image(systemName: symbol)
                                    .font(.caption2.weight(.semibold))
                            }
                            Text(option.title)
                                .font(.subheadline.weight(.semibold))
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .background(
                            isSelected ? pillTint : RoastTheme.elevatedSurface,
                            in: Capsule()
                        )
                        .overlay {
                            if !isSelected {
                                Capsule()
                                    .strokeBorder(.primary.opacity(0.08), lineWidth: 1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.vertical, 2)
        }
        .scrollClipDisabled()
    }

    // MARK: - Empty States

    @ViewBuilder
    private var emptyStateView: some View {
        if store.brews.isEmpty {
            ContentUnavailableView {
                Label("No Brews Yet", systemImage: "cup.and.saucer")
            } description: {
                Text("Record your first specialty coffee recipe to start building your brew journal.")
            } actions: {
                Button("Log First Brew") {
                    showingLogBrewSheet = true
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.vertical, 28)
        } else {
            ContentUnavailableView {
                Label("No Matching Brews", systemImage: "magnifyingglass")
            } description: {
                Text("Try another search term or clear your active brew filters.")
            } actions: {
                Button("Clear Filters") {
                    withAnimation {
                        searchText = ""
                        selectedFilter = .all
                        showFavoritesOnly = false
                    }
                }
                .buttonStyle(.bordered)
            }
            .padding(.vertical, 28)
        }
    }
}

// MARK: - Brew Row

private struct BrewRowView: View {
    let brew: Brew
    let onToggleFavorite: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Top line: Coffee name + Favorite toggle
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(brew.coffeeName)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(brew.roaster)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Button(action: onToggleFavorite) {
                    Image(systemName: brew.isFavorite ? "heart.fill" : "heart")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(brew.isFavorite ? RoastTheme.favoriteRed : Color.secondary.opacity(0.45))
                        .padding(4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(brew.isFavorite ? "Remove from Favorites" : "Mark as Favorite")
            }

            // Middle line: Method badge + Dose/Yield/Ratio + Time
            HStack(spacing: 8) {
                MethodBadge(method: brew.method, compact: true)

                Text(brew.formattedDoseYieldRatio)
                    .font(.caption.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 4)

                Label(brew.formattedTime, systemImage: "clock")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            // Bottom line: Tasting notes preview + Star rating
            HStack(alignment: .center, spacing: 8) {
                if !brew.tastingNotes.isEmpty {
                    Text(brew.tastingNotes)
                        .font(.caption)
                        .italic()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                StarRatingView(rating: brew.rating, font: .caption2)
            }
        }
        .padding(.vertical, 4)
    }
}
