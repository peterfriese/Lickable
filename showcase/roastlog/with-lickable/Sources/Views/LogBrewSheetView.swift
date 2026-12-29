import SwiftUI

struct LogBrewSheetView: View {
    @Environment(\.dismiss) private var dismiss

    let onSave: (Brew) -> Void

    @State private var coffeeName = ""
    @State private var roaster = ""
    @State private var origin = ""
    @State private var roastLevel: RoastLevel = .light
    @State private var method: BrewMethod = .v60
    @State private var doseGrams: Double = 18
    @State private var yieldGrams: Double = 300
    @State private var waterTempCelsius: Int = 93
    @State private var grindSetting = "22"
    @State private var brewMinutes: Int = 3
    @State private var brewSeconds: Int = 0
    @State private var rating: Int = 4
    @State private var isFavorite = false
    @State private var tastingNotes = ""
    @State private var didCustomizeRecipeValues = false
    @State private var isShowingDiscardDialog = false

    private var totalBrewSeconds: Int {
        brewMinutes * 60 + brewSeconds
    }

    private var calculatedRatio: String {
        guard doseGrams > 0 else { return "1:0.0" }
        return String(format: "1:%.1f", yieldGrams / doseGrams)
    }

    private var canSave: Bool {
        !coffeeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !roaster.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var hasUnsavedChanges: Bool {
        !coffeeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !roaster.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !origin.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || roastLevel != .light
            || method != .v60
            || doseGrams != 18
            || yieldGrams != 300
            || waterTempCelsius != 93
            || grindSetting != "22"
            || brewMinutes != 3
            || brewSeconds != 0
            || rating != 4
            || isFavorite
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Coffee") {
                    TextField("Coffee Name", text: $coffeeName)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)

                    TextField("Roaster", text: $roaster)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)

                    TextField("Origin (optional)", text: $origin)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)

                    Picker("Roast Level", selection: $roastLevel) {
                        ForEach(RoastLevel.allCases) { level in
                            Text(level.rawValue)
                                .tag(level)
                        }
                    }
                }

                Section("Brew Method") {
                    Picker("Method", selection: $method) {
                        ForEach(BrewMethod.allCases) { brewMethod in
                            Text(brewMethod.rawValue)
                                .tag(brewMethod)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: method) { _, newMethod in
                        guard !didCustomizeRecipeValues else { return }
                        doseGrams = newMethod.defaultDose
                        yieldGrams = newMethod.defaultYield
                        waterTempCelsius = newMethod.defaultTempCelsius
                        grindSetting = newMethod.defaultGrind
                        brewMinutes = newMethod.defaultDurationSeconds / 60
                        brewSeconds = newMethod.defaultDurationSeconds % 60
                    }
                }

                Section("Extraction Parameters") {
                    Stepper(value: $doseGrams, in: 5...60, step: 0.5) {
                        LabeledContent("Dose") {
                            Text(Brew.formatGrams(doseGrams))
                                .monospacedDigit()
                                .contentTransition(.numericText())
                        }
                    }
                    .onChange(of: doseGrams) { _, _ in
                        didCustomizeRecipeValues = true
                    }

                    Stepper(value: $yieldGrams, in: 20...1000, step: 5) {
                        LabeledContent("Water Yield") {
                            Text(Brew.formatGrams(yieldGrams))
                                .monospacedDigit()
                                .contentTransition(.numericText())
                        }
                    }
                    .onChange(of: yieldGrams) { _, _ in
                        didCustomizeRecipeValues = true
                    }

                    LabeledContent("Brew Ratio") {
                        Text(calculatedRatio)
                            .font(.headline)
                            .foregroundStyle(Color.accentColor)
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    }

                    Stepper(value: $waterTempCelsius, in: 80...100, step: 1) {
                        LabeledContent("Water Temp") {
                            Text("\(waterTempCelsius)°C")
                                .monospacedDigit()
                                .contentTransition(.numericText())
                        }
                    }
                    .onChange(of: waterTempCelsius) { _, _ in
                        didCustomizeRecipeValues = true
                    }

                    LabeledContent("Grind Setting") {
                        TextField("22", text: $grindSetting)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 120)
                            .onChange(of: grindSetting) { _, _ in
                                didCustomizeRecipeValues = true
                            }
                    }
                }

                Section("Brew Time") {
                    LabeledContent("Total Time") {
                        Text(Brew.formatDuration(totalBrewSeconds))
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    }

                    Stepper(value: $brewMinutes, in: 0...15) {
                        LabeledContent("Minutes") {
                            Text("\(brewMinutes) min")
                                .monospacedDigit()
                        }
                    }
                    .onChange(of: brewMinutes) { _, _ in
                        didCustomizeRecipeValues = true
                    }

                    Stepper(value: $brewSeconds, in: 0...59, step: 1) {
                        LabeledContent("Seconds") {
                            Text("\(brewSeconds) sec")
                                .monospacedDigit()
                        }
                    }
                    .onChange(of: brewSeconds) { _, _ in
                        didCustomizeRecipeValues = true
                    }
                }

                Section("Rating & Tasting Notes") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Rating")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        InteractiveStarRatingControl(rating: $rating)
                    }

                    Toggle(isOn: $isFavorite) {
                        Label("Mark as Favorite", systemImage: isFavorite ? "bookmark.fill" : "bookmark")
                    }
                    .tint(Color("RoastGold"))

                    TextField(
                        "Tasting notes (e.g., Bergamot, white peach, jasmine)",
                        text: $tastingNotes,
                        axis: .vertical
                    )
                    .lineLimit(3...6)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Log New Brew")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasUnsavedChanges {
                            isShowingDiscardDialog = true
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveBrew()
                    }
                    .disabled(!canSave)
                }
            }
            .interactiveDismissDisabled(hasUnsavedChanges)
            .confirmationDialog(
                "Discard New Brew?",
                isPresented: $isShowingDiscardDialog,
                titleVisibility: .visible
            ) {
                Button("Discard Brew", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("Your unsaved brew details will be lost.")
            }
        }
    }

    private func saveBrew() {
        let newBrew = Brew(
            coffeeName: coffeeName.trimmingCharacters(in: .whitespacesAndNewlines),
            roaster: roaster.trimmingCharacters(in: .whitespacesAndNewlines),
            origin: origin.trimmingCharacters(in: .whitespacesAndNewlines),
            roastLevel: roastLevel,
            method: method,
            doseGrams: doseGrams,
            yieldGrams: yieldGrams,
            brewTimeSeconds: max(1, totalBrewSeconds),
            waterTempCelsius: waterTempCelsius,
            grindSetting: grindSetting.trimmingCharacters(in: .whitespacesAndNewlines),
            rating: rating,
            tastingNotes: tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            isFavorite: isFavorite,
            brewedAt: .now
        )
        onSave(newBrew)
        dismiss()
    }
}
