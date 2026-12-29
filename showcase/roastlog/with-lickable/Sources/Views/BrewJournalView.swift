import SwiftUI

struct BrewJournalView: View {
    @Environment(BrewStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let onStartTimer: (Brew) -> Void

    @State private var searchText = ""
    @State private var selectedMethod: BrewMethodFilter = .all
    @State private var isPresentingLogSheet = false
    @State private var brewPendingDeletion: Brew?
    @State private var favoriteFeedbackCount = 0
    @State private var deleteFeedbackCount = 0
    @State private var saveFeedbackCount = 0

    private var filteredBrews: [Brew] {
        store.filteredBrews(searchText: searchText, methodFilter: selectedMethod)
    }

    private var isDeleteDialogPresented: Binding<Bool> {
        Binding(
            get: { brewPendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    brewPendingDeletion = nil
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            List {
                if !store.brews.isEmpty {
                    summarySection
                    filterSection
                }

                brewsSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("RoastLog")
            .searchable(text: $searchText, prompt: "Coffee, roaster, or notes")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isPresentingLogSheet = true
                    } label: {
                        Label("Log Brew", systemImage: "plus")
                    }
                }
            }
            .navigationDestination(for: UUID.self) { brewID in
                BrewDetailView(brewID: brewID, onStartTimer: onStartTimer)
            }
            .sheet(isPresented: $isPresentingLogSheet) {
                LogBrewSheetView { newBrew in
                    store.addBrew(newBrew)
                    saveFeedbackCount += 1
                }
            }
            .confirmationDialog(
                "Delete Brew?",
                isPresented: isDeleteDialogPresented,
                titleVisibility: .visible,
                presenting: brewPendingDeletion
            ) { brew in
                Button("Delete Brew", role: .destructive) {
                    store.deleteBrew(id: brew.id)
                    brewPendingDeletion = nil
                    deleteFeedbackCount += 1
                }
                Button("Cancel", role: .cancel) {
                    brewPendingDeletion = nil
                }
            } message: { brew in
                Text("Remove \(brew.coffeeName) by \(brew.roaster) from your brew journal? This cannot be undone.")
            }
            .sensoryFeedback(.selection, trigger: favoriteFeedbackCount)
            .sensoryFeedback(.warning, trigger: deleteFeedbackCount)
            .sensoryFeedback(.success, trigger: saveFeedbackCount)
        }
    }

    private var summarySection: some View {
        Section {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .bottom, spacing: 12) {
                    summaryMetrics
                }
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 12) {
                    summaryMetrics
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private var summaryMetrics: some View {
        SummaryMetricView(
            title: "Total Brews",
            value: "\(store.totalBrews)",
            systemImage: "cup.and.saucer",
            tint: Color.accentColor
        )
        SummaryMetricView(
            title: "Avg Rating",
            value: store.formattedAverageRating,
            systemImage: "star.fill",
            tint: Color("RoastGold")
        )
        SummaryMetricView(
            title: "Favorites",
            value: "\(store.favoriteCount)",
            systemImage: "bookmark.fill",
            tint: Color("BloomTint")
        )
    }

    @ViewBuilder
    private var filterSection: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Section {
                Picker("Brew Method", selection: $selectedMethod) {
                    ForEach(BrewMethodFilter.allCases) { filter in
                        Text(filter.rawValue)
                            .tag(filter)
                    }
                }
                .pickerStyle(.menu)
            }
        } else {
            Section {
                Picker("Brew Method", selection: $selectedMethod) {
                    ForEach(BrewMethodFilter.allCases) { filter in
                        Text(filter.rawValue)
                            .tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                .listRowBackground(Color.clear)
            }
        }
    }

    @ViewBuilder
    private var brewsSection: some View {
        if store.brews.isEmpty {
            Section {
                ContentUnavailableView {
                    Label("No Brews Logged", systemImage: "cup.and.saucer")
                } description: {
                    Text("Record your first pour-over or espresso to track ratios, grind settings, and tasting notes.")
                } actions: {
                    Button("Log Brew") {
                        isPresentingLogSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        } else if filteredBrews.isEmpty {
            Section {
                if !searchText.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    ContentUnavailableView {
                        Label("No \(selectedMethod.rawValue) Brews", systemImage: "cup.and.saucer")
                    } description: {
                        Text("You haven't logged a \(selectedMethod.rawValue) recipe yet.")
                    } actions: {
                        Button("Show All Methods") {
                            selectedMethod = .all
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
        } else {
            Section {
                ForEach(filteredBrews) { brew in
                    NavigationLink(value: brew.id) {
                        BrewRowView(brew: brew)
                    }
                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                        Button {
                            store.toggleFavorite(id: brew.id)
                            favoriteFeedbackCount += 1
                        } label: {
                            Label(
                                brew.isFavorite ? "Unfavorite" : "Favorite",
                                systemImage: brew.isFavorite ? "star.slash" : "star"
                            )
                        }
                        .tint(Color("RoastGold"))
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            brewPendingDeletion = brew
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .contextMenu {
                        Button {
                            store.toggleFavorite(id: brew.id)
                            favoriteFeedbackCount += 1
                        } label: {
                            Label(
                                brew.isFavorite ? "Remove Favorite" : "Favorite Recipe",
                                systemImage: brew.isFavorite ? "star.slash" : "star"
                            )
                        }

                        Button {
                            onStartTimer(brew)
                        } label: {
                            Label("Brew in Timer", systemImage: "timer")
                        }

                        Button(role: .destructive) {
                            brewPendingDeletion = brew
                        } label: {
                            Label("Delete Brew", systemImage: "trash")
                        }
                    }
                }
            } header: {
                Text(sectionHeaderTitle)
            }
        }
    }

    private var sectionHeaderTitle: String {
        let count = filteredBrews.count
        let noun = count == 1 ? "Brew" : "Brews"
        if selectedMethod == .all {
            return "\(count) \(noun)"
        }
        return "\(selectedMethod.rawValue) · \(count) \(noun)"
    }
}

private struct SummaryMetricView: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.caption)
                    .foregroundStyle(tint)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tint)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct BrewRowView: View {
    let brew: Brew

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(brew.coffeeName)
                        .font(.headline)
                        .foregroundStyle(.primary)

                    if brew.isFavorite {
                        Image(systemName: "bookmark.fill")
                            .font(.footnote)
                            .foregroundStyle(Color("RoastGold"))
                            .accessibilityLabel("Favorite")
                    }
                }

                HStack(spacing: 6) {
                    Text(brew.roaster)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("·")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)

                    HStack(spacing: 4) {
                        Image(systemName: brew.method.systemImage)
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)
                        Text(brew.method.rawValue)
                            .font(.subheadline.weight(.medium))
                    }
                    .foregroundStyle(Color.accentColor)
                }

                HStack(spacing: 8) {
                    Text(brew.formattedDoseYieldRatio)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()

                    Text("·")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)

                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                            .font(.caption)
                            .accessibilityHidden(true)
                        Text(brew.formattedBrewTime)
                            .font(.footnote)
                            .monospacedDigit()
                    }
                    .foregroundStyle(.secondary)
                }

                if !brew.tastingNotes.isEmpty {
                    Text(brew.tastingNotes)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .italic()
                        .lineLimit(2)
                }

                StarRatingDisplay(rating: brew.rating)
                    .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
