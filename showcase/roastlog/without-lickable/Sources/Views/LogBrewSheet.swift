import SwiftUI

struct LogBrewPrefill: Sendable {
    let coffeeName: String
    let roaster: String
    let method: BrewMethod
    let doseGrams: Double
    let yieldGrams: Double
    let waterTempCelsius: Int
    let grindSetting: String
    let brewTimeSeconds: Int

    init(from recipe: TimerRecipe, elapsedSeconds: Int) {
        self.coffeeName = recipe.isCustomFromJournal ? recipe.name : ""
        self.roaster = ""
        self.method = recipe.method
        self.doseGrams = recipe.doseGrams
        self.yieldGrams = recipe.yieldGrams
        self.waterTempCelsius = recipe.waterTempCelsius
        self.grindSetting = recipe.grindSetting
        self.brewTimeSeconds = max(1, elapsedSeconds > 0 ? elapsedSeconds : recipe.totalDurationSeconds)
    }
}

struct LogBrewSheet: View {
    @Environment(BrewStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private let initialSnapshot: FormSnapshot

    @State private var coffeeName: String
    @State private var roaster: String
    @State private var origin: String
    @State private var roastLevel: RoastLevel
    @State private var method: BrewMethod
    @State private var doseGrams: Double
    @State private var yieldGrams: Double
    @State private var waterTempCelsius: Int
    @State private var grindSetting: String
    @State private var brewMinutes: Int
    @State private var brewSeconds: Int
    @State private var rating: Int
    @State private var isFavorite: Bool
    @State private var tastingNotes: String

    @State private var showingDiscardAlert = false
    @State private var saveTrigger = 0
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case coffeeName
        case roaster
        case origin
        case dose
        case yield
        case grind
        case notes
    }

    private struct FormSnapshot: Equatable {
        let coffeeName: String
        let roaster: String
        let origin: String
        let roastLevel: RoastLevel
        let method: BrewMethod
        let doseGrams: Double
        let yieldGrams: Double
        let waterTempCelsius: Int
        let grindSetting: String
        let brewMinutes: Int
        let brewSeconds: Int
        let rating: Int
        let isFavorite: Bool
        let tastingNotes: String
    }

    init(prefill: LogBrewPrefill? = nil) {
        let initialMethod = prefill?.method ?? .v60
        let initialDose = prefill?.doseGrams ?? initialMethod.defaultDoseGrams
        let initialYield = prefill?.yieldGrams ?? initialMethod.defaultYieldGrams
        let initialTemp = prefill?.waterTempCelsius ?? initialMethod.defaultTempCelsius
        let initialGrind = prefill?.grindSetting ?? initialMethod.defaultGrindSetting
        let totalSecs = prefill?.brewTimeSeconds ?? initialMethod.defaultDurationSeconds
        let initialMinutes = totalSecs / 60
        let initialSeconds = totalSecs % 60
        let initialCoffee = prefill?.coffeeName ?? ""
        let initialRoaster = prefill?.roaster ?? ""

        let snapshot = FormSnapshot(
            coffeeName: initialCoffee,
            roaster: initialRoaster,
            origin: "",
            roastLevel: .light,
            method: initialMethod,
            doseGrams: initialDose,
            yieldGrams: initialYield,
            waterTempCelsius: initialTemp,
            grindSetting: initialGrind,
            brewMinutes: initialMinutes,
            brewSeconds: initialSeconds,
            rating: 4,
            isFavorite: false,
            tastingNotes: ""
        )

        self.initialSnapshot = snapshot
        self._coffeeName = State(initialValue: snapshot.coffeeName)
        self._roaster = State(initialValue: snapshot.roaster)
        self._origin = State(initialValue: snapshot.origin)
        self._roastLevel = State(initialValue: snapshot.roastLevel)
        self._method = State(initialValue: snapshot.method)
        self._doseGrams = State(initialValue: snapshot.doseGrams)
        self._yieldGrams = State(initialValue: snapshot.yieldGrams)
        self._waterTempCelsius = State(initialValue: snapshot.waterTempCelsius)
        self._grindSetting = State(initialValue: snapshot.grindSetting)
        self._brewMinutes = State(initialValue: snapshot.brewMinutes)
        self._brewSeconds = State(initialValue: snapshot.brewSeconds)
        self._rating = State(initialValue: snapshot.rating)
        self._isFavorite = State(initialValue: snapshot.isFavorite)
        self._tastingNotes = State(initialValue: snapshot.tastingNotes)
    }

    private var currentSnapshot: FormSnapshot {
        FormSnapshot(
            coffeeName: coffeeName,
            roaster: roaster,
            origin: origin,
            roastLevel: roastLevel,
            method: method,
            doseGrams: doseGrams,
            yieldGrams: yieldGrams,
            waterTempCelsius: waterTempCelsius,
            grindSetting: grindSetting,
            brewMinutes: brewMinutes,
            brewSeconds: brewSeconds,
            rating: rating,
            isFavorite: isFavorite,
            tastingNotes: tastingNotes
        )
    }

    private var hasUnsavedChanges: Bool {
        currentSnapshot != initialSnapshot
    }

    private var totalBrewSeconds: Int {
        brewMinutes * 60 + brewSeconds
    }

    private var canSave: Bool {
        !coffeeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !roaster.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && doseGrams > 0
            && yieldGrams > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                // Coffee Info
                Section("Coffee") {
                    TextField("Coffee Name (e.g. Ethiopia Guji)", text: $coffeeName)
                        .textInputAutocapitalization(.words)
                        .focused($focusedField, equals: .coffeeName)

                    TextField("Roaster (e.g. La Cabra)", text: $roaster)
                        .textInputAutocapitalization(.words)
                        .focused($focusedField, equals: .roaster)

                    TextField("Origin (optional)", text: $origin)
                        .textInputAutocapitalization(.words)
                        .focused($focusedField, equals: .origin)

                    Picker("Roast Level", selection: $roastLevel) {
                        ForEach(RoastLevel.allCases) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }
                }

                // Recipe & Ratio
                Section {
                    Picker("Brew Method", selection: $method) {
                        ForEach(BrewMethod.allCases) { item in
                            Label(item.rawValue, systemImage: item.symbolName)
                                .tag(item)
                        }
                    }

                    HStack {
                        Text("Dose")
                        Spacer()
                        TextField("18", value: $doseGrams, format: .number.precision(.fractionLength(0...1)))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .frame(width: 72)
                            .focused($focusedField, equals: .dose)
                        Text("g")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Water Yield")
                        Spacer()
                        TextField("300", value: $yieldGrams, format: .number.precision(.fractionLength(0...1)))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .frame(width: 72)
                            .focused($focusedField, equals: .yield)
                        Text("g")
                            .foregroundStyle(.secondary)
                    }

                    // Live Ratio Row
                    HStack {
                        Label("Brew Ratio", systemImage: "divide.circle")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(BrewFormatting.ratio(dose: doseGrams, yield: yieldGrams))
                            .font(.headline)
                            .monospacedDigit()
                            .foregroundStyle(RoastTheme.color(for: method))
                    }

                    Stepper(value: $waterTempCelsius, in: 75...100) {
                        HStack {
                            Text("Water Temp")
                            Spacer()
                            Text("\(waterTempCelsius)°C")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack {
                        Text("Grind Setting")
                        Spacer()
                        TextField("22", text: $grindSetting)
                            .multilineTextAlignment(.trailing)
                            .monospacedDigit()
                            .frame(width: 90)
                            .focused($focusedField, equals: .grind)
                    }
                } header: {
                    Text("Recipe")
                }

                // Brew Time
                Section {
                    HStack {
                        Text("Total Brew Time")
                        Spacer()
                        Text(BrewFormatting.duration(totalBrewSeconds))
                            .font(.headline)
                            .monospacedDigit()
                            .foregroundStyle(RoastTheme.color(for: method))
                    }

                    Stepper(value: $brewMinutes, in: 0...15) {
                        HStack {
                            Text("Minutes")
                            Spacer()
                            Text("\(brewMinutes) min")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }

                    Stepper(value: $brewSeconds, in: 0...59) {
                        HStack {
                            Text("Seconds")
                            Spacer()
                            Text("\(brewSeconds) sec")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Time")
                }

                // Rating & Notes
                Section("Tasting & Rating") {
                    HStack {
                        Text("Rating")
                        Spacer()
                        InteractiveStarRatingPicker(rating: $rating, starSize: .title3)
                    }
                    .padding(.vertical, 2)

                    Toggle(isOn: $isFavorite) {
                        Label("Mark as Favorite", systemImage: isFavorite ? "heart.fill" : "heart")
                    }
                    .tint(RoastTheme.favoriteRed)

                    TextField(
                        "Tasting notes (e.g. Jasmine, peach, sweet finish)",
                        text: $tastingNotes,
                        axis: .vertical
                    )
                    .lineLimit(3...6)
                    .focused($focusedField, equals: .notes)
                }
            }
            .navigationTitle("Log New Brew")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(hasUnsavedChanges)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasUnsavedChanges {
                            showingDiscardAlert = true
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveBrew()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }

                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                }
            }
            .onChange(of: method) { oldMethod, newMethod in
                if doseGrams == oldMethod.defaultDoseGrams {
                    doseGrams = newMethod.defaultDoseGrams
                }
                if yieldGrams == oldMethod.defaultYieldGrams {
                    yieldGrams = newMethod.defaultYieldGrams
                }
                if waterTempCelsius == oldMethod.defaultTempCelsius {
                    waterTempCelsius = newMethod.defaultTempCelsius
                }
                if grindSetting == oldMethod.defaultGrindSetting {
                    grindSetting = newMethod.defaultGrindSetting
                }
                if totalBrewSeconds == oldMethod.defaultDurationSeconds {
                    brewMinutes = newMethod.defaultDurationSeconds / 60
                    brewSeconds = newMethod.defaultDurationSeconds % 60
                }
            }
            .confirmationDialog(
                "Discard New Brew?",
                isPresented: $showingDiscardAlert,
                titleVisibility: .visible
            ) {
                Button("Discard Changes", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("You have unsaved changes. Are you sure you want to discard this brew?")
            }
            .sensoryFeedback(.success, trigger: saveTrigger)
        }
    }

    private func saveBrew() {
        let newBrew = Brew(
            coffeeName: coffeeName.trimmingCharacters(in: .whitespacesAndNewlines),
            roaster: roaster.trimmingCharacters(in: .whitespacesAndNewlines),
            origin: origin.trimmingCharacters(in: .whitespacesAndNewlines),
            roastLevel: roastLevel,
            method: method,
            doseGrams: max(0.1, doseGrams),
            yieldGrams: max(1, yieldGrams),
            brewTimeSeconds: max(1, totalBrewSeconds),
            waterTempCelsius: waterTempCelsius,
            grindSetting: grindSetting.trimmingCharacters(in: .whitespacesAndNewlines),
            rating: rating,
            tastingNotes: tastingNotes.trimmingCharacters(in: .whitespacesAndNewlines),
            isFavorite: isFavorite,
            brewedAt: .now
        )

        store.addBrew(newBrew)
        store.selectedTab = .journal
        saveTrigger += 1
        dismiss()
    }
}
