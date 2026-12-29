import SwiftUI

struct BrewDetailView: View {
    @Environment(BrewStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let brewID: UUID
    let onStartTimer: (Brew) -> Void

    @State private var isShowingDeleteDialog = false
    @State private var favoriteFeedbackCount = 0
    @State private var timerLaunchCount = 0

    private var brew: Brew? {
        store.brew(for: brewID)
    }

    var body: some View {
        Group {
            if let brew {
                detailList(for: brew)
            } else {
                ContentUnavailableView(
                    "Brew Unavailable",
                    systemImage: "cup.and.saucer",
                    description: Text("This brew has been removed from your journal.")
                )
            }
        }
        .navigationTitle("Brew Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let brew {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.toggleFavorite(id: brew.id)
                        favoriteFeedbackCount += 1
                    } label: {
                        Image(systemName: brew.isFavorite ? "bookmark.fill" : "bookmark")
                    }
                    .tint(brew.isFavorite ? Color("RoastGold") : nil)
                    .accessibilityLabel(brew.isFavorite ? "Remove from favorites" : "Add to favorites")
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        isShowingDeleteDialog = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .accessibilityLabel("Delete brew")
                }
            }
        }
        .confirmationDialog(
            "Delete Brew?",
            isPresented: $isShowingDeleteDialog,
            titleVisibility: .visible
        ) {
            if let brew {
                Button("Delete Brew", role: .destructive) {
                    store.deleteBrew(id: brew.id)
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            if let brew {
                Text("Remove \(brew.coffeeName) by \(brew.roaster) from your journal? This cannot be undone.")
            }
        }
        .sensoryFeedback(.selection, trigger: favoriteFeedbackCount)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: timerLaunchCount)
    }

    private func detailList(for brew: Brew) -> some View {
        let ratingBinding = Binding<Int>(
            get: { brew.rating },
            set: { store.updateRating(id: brew.id, rating: $0) }
        )

        let favoriteBinding = Binding<Bool>(
            get: { brew.isFavorite },
            set: { newValue in
                if newValue != brew.isFavorite {
                    store.toggleFavorite(id: brew.id)
                    favoriteFeedbackCount += 1
                }
            }
        )

        return List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(brew.coffeeName)
                                .font(.title2.bold())
                                .foregroundStyle(.primary)

                            Text(brew.roaster)
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }

                        Spacer(minLength: 8)

                        HStack(spacing: 5) {
                            Image(systemName: brew.method.systemImage)
                                .font(.caption.weight(.semibold))
                                .accessibilityHidden(true)
                            Text(brew.method.rawValue)
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.accentColor.opacity(0.14), in: Capsule())
                    }

                    Text("\(brew.formattedDoseYieldRatio) · \(brew.formattedBrewTime) · \(brew.formattedWaterTemp)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)

                Button {
                    timerLaunchCount += 1
                    onStartTimer(brew)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "timer")
                            .accessibilityHidden(true)
                        Text("Brew This Recipe in Timer")
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .tint(Color.accentColor)
            }

            Section("Evaluation") {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Rating")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    InteractiveStarRatingControl(rating: ratingBinding)
                }

                Toggle(isOn: favoriteBinding) {
                    Label("Favorite Recipe", systemImage: brew.isFavorite ? "bookmark.fill" : "bookmark")
                }
                .tint(Color("RoastGold"))
            }

            Section("Recipe Parameters") {
                LabeledContent("Origin", value: brew.origin.isEmpty ? "Unspecified" : brew.origin)
                LabeledContent("Roast Level", value: brew.roastLevel.rawValue)
                LabeledContent("Grind Setting") {
                    Text(brew.grindSetting.isEmpty ? "—" : brew.grindSetting)
                        .monospacedDigit()
                }
                LabeledContent("Water Temperature") {
                    Text(brew.formattedWaterTemp)
                        .monospacedDigit()
                }
                LabeledContent("Dose") {
                    Text(brew.formattedDose)
                        .monospacedDigit()
                }
                LabeledContent("Water Yield") {
                    Text(brew.formattedYield)
                        .monospacedDigit()
                }
                LabeledContent("Brew Ratio") {
                    Text(brew.formattedRatio)
                        .monospacedDigit()
                }
                LabeledContent("Total Time") {
                    Text(brew.formattedBrewTime)
                        .monospacedDigit()
                }
            }

            Section("Tasting Notes") {
                if brew.tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("No tasting notes recorded.")
                        .foregroundStyle(.secondary)
                } else {
                    Text(brew.tastingNotes)
                        .font(.body)
                        .foregroundStyle(.primary)
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}
