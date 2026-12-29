import SwiftUI

struct BrewDetailView: View {
    @Environment(BrewStore.self) private var store
    @Environment(BrewTimerModel.self) private var timer
    @Environment(\.dismiss) private var dismiss

    let brewID: UUID

    @State private var showingDeleteConfirmation = false
    @State private var favoriteTrigger = 0

    private var brew: Brew? {
        store.brew(for: brewID)
    }

    var body: some View {
        Group {
            if let brew {
                detailContent(for: brew)
            } else {
                ContentUnavailableView(
                    "Brew Not Found",
                    systemImage: "cup.and.saucer",
                    description: Text("This brew entry may have been removed.")
                )
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func detailContent(for brew: Brew) -> some View {
        let methodColor = RoastTheme.color(for: brew.method)

        return ScrollView {
            VStack(spacing: 18) {
                // Hero Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        MethodBadge(method: brew.method)

                        Text(brew.roastLevel.rawValue)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(.tertiarySystemGroupedBackground), in: Capsule())

                        Spacer()

                        if brew.isFavorite {
                            Label("Favorite", systemImage: "heart.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(RoastTheme.favoriteRed)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(brew.coffeeName)
                            .font(.title.weight(.bold))
                            .foregroundStyle(.primary)

                        Text(brew.roaster)
                            .font(.title3.weight(.medium))
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 14) {
                        if !brew.origin.isEmpty {
                            Label(brew.origin, systemImage: "mappin.and.ellipse")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        Label(
                            brew.brewedAt.formatted(date: .abbreviated, time: .shortened),
                            systemImage: "calendar"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Interactive Rating & Favorite Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Your Rating")
                            .font(.headline)
                        Spacer()
                        Text("\(brew.rating) / 5")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        InteractiveStarRatingPicker(
                            rating: Binding(
                                get: { brew.rating },
                                set: { store.updateRating(id: brew.id, rating: $0) }
                            )
                        )

                        Spacer()

                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                store.toggleFavorite(id: brew.id)
                                favoriteTrigger += 1
                            }
                        } label: {
                            Label(
                                brew.isFavorite ? "Saved" : "Favorite",
                                systemImage: brew.isFavorite ? "heart.fill" : "heart"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(brew.isFavorite ? RoastTheme.favoriteRed : .primary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                brew.isFavorite
                                    ? RoastTheme.favoriteRed.opacity(0.14)
                                    : Color(.tertiarySystemGroupedBackground),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(18)
                .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Recipe Parameters Grid
                VStack(alignment: .leading, spacing: 12) {
                    Text("Recipe Parameters")
                        .font(.headline)

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)
                        ],
                        spacing: 12
                    ) {
                        parameterTile(
                            title: "Dose",
                            value: BrewFormatting.grams(brew.doseGrams),
                            icon: "scalemass.fill",
                            tint: methodColor
                        )
                        parameterTile(
                            title: "Yield",
                            value: BrewFormatting.grams(brew.yieldGrams),
                            icon: "drop.fill",
                            tint: methodColor
                        )
                        parameterTile(
                            title: "Brew Ratio",
                            value: brew.formattedRatio,
                            icon: "divide.circle.fill",
                            tint: methodColor
                        )
                        parameterTile(
                            title: "Total Time",
                            value: brew.formattedTime,
                            icon: "clock.fill",
                            tint: methodColor
                        )
                        parameterTile(
                            title: "Water Temp",
                            value: "\(brew.waterTempCelsius)°C",
                            icon: "thermometer.medium",
                            tint: methodColor
                        )
                        parameterTile(
                            title: "Grind Setting",
                            value: brew.grindSetting.isEmpty ? "—" : brew.grindSetting,
                            icon: "dial.medium.fill",
                            tint: methodColor
                        )
                    }
                }
                .padding(18)
                .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Origin & Roast Details
                VStack(alignment: .leading, spacing: 12) {
                    Text("Coffee Profile")
                        .font(.headline)

                    VStack(spacing: 10) {
                        profileRow(label: "Origin", value: brew.origin.isEmpty ? "Not specified" : brew.origin)
                        Divider()
                        profileRow(label: "Roast Level", value: brew.roastLevel.rawValue)
                        Divider()
                        profileRow(label: "Brew Method", value: brew.method.rawValue)
                    }
                }
                .padding(18)
                .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Tasting Notes Card
                VStack(alignment: .leading, spacing: 10) {
                    Label("Tasting Notes", systemImage: "quote.opening")
                        .font(.headline)

                    if brew.tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("No tasting notes recorded for this brew.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(brew.tastingNotes)
                            .font(.body)
                            .italic()
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 24)
        }
        .background(RoastTheme.groupedBackground)
        .safeAreaBar(edge: .bottom) {
            HStack {
                Button {
                    timer.loadFromBrew(brew)
                    store.selectedTab = .timer
                } label: {
                    Label("Launch Brew Timer", systemImage: "timer")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                }
                .buttonStyle(.glassProminent)
                .tint(methodColor)
                .buttonBorderShape(.capsule)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        store.toggleFavorite(id: brew.id)
                        favoriteTrigger += 1
                    }
                } label: {
                    Image(systemName: brew.isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(brew.isFavorite ? RoastTheme.favoriteRed : .primary)
                }
                .accessibilityLabel(brew.isFavorite ? "Remove Favorite" : "Add Favorite")
            }

            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete Brew")
            }
        }
        .confirmationDialog(
            "Delete Brew?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete \"\(brew.coffeeName)\"", role: .destructive) {
                store.deleteBrew(brew)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This brew entry will be permanently removed from your journal.")
        }
        .sensoryFeedback(.selection, trigger: favoriteTrigger)
    }

    private func parameterTile(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Text(value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func profileRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
        }
    }
}
