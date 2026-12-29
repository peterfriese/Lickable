import SwiftUI

struct AddRecordSheet: View {
    @Bindable var store: LibraryStore

    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var artist: String = ""
    @State private var yearText: String = "2024"
    @State private var label: String = ""
    @State private var genre: String = ""
    @State private var selectedCrate: Crate = .lateNightJazz
    @State private var selectedFormat: PressingFormat = .lp12
    @State private var pressingInfo: String = ""
    @State private var notes: String = ""
    @State private var isFavorite: Bool = false
    @State private var artworkStyle: SleeveArtworkStyle = .blueNoteBlocks
    @State private var paletteIndex: Int = 0
    @State private var isShowingDiscardConfirmation = false
    @State private var saveTriggerCount: Int = 0

    private var hasUnsavedChanges: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !artist.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !genre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !pressingInfo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || isFavorite
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !artist.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var parsedYear: Int {
        let digits = Int(yearText.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 2024
        return min(max(digits, 1900), 2030)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(alignment: .center, spacing: 16) {
                        VinylSleeveArtwork(
                            title: title.isEmpty ? "Untitled LP" : title,
                            artist: artist.isEmpty ? "Artist" : artist,
                            label: label.isEmpty ? "Private Press" : label,
                            year: parsedYear,
                            style: artworkStyle,
                            paletteIndex: paletteIndex,
                            cornerRadius: 10
                        )
                        .frame(width: 108, height: 108)

                        VStack(alignment: .leading, spacing: 8) {
                            Picker("Motif", selection: $artworkStyle) {
                                ForEach(SleeveArtworkStyle.allCases) { style in
                                    Text(style.displayName).tag(style)
                                }
                            }
                            .pickerStyle(.menu)

                            Stepper(value: $paletteIndex, in: 0...(SleevePalette.presets.count - 1)) {
                                Text("Palette \(paletteIndex + 1)")
                                    .font(.subheadline)
                                    .monospacedDigit()
                            }
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Sleeve Artwork")
                }

                Section("Album Details") {
                    TextField("Album Title", text: $title)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)

                    TextField("Artist", text: $artist)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)

                    TextField("Release Year", text: $yearText)
                        .keyboardType(.numberPad)

                    TextField("Record Label", text: $label)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)

                    TextField("Genre", text: $genre)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)
                }

                Section("Crate & Pressing") {
                    Picker("Crate", selection: $selectedCrate) {
                        ForEach(Crate.assignableCrates) { crate in
                            Text(crate.displayName).tag(crate)
                        }
                    }

                    Picker("Format", selection: $selectedFormat) {
                        ForEach(PressingFormat.allCases) { format in
                            Text(format.displayName).tag(format)
                        }
                    }

                    TextField("Pressing Notes (e.g., 180g Gatefold)", text: $pressingInfo)
                        .submitLabel(.next)

                    Toggle("Mark as Favorite", isOn: $isFavorite)
                }

                Section("Listening Notes") {
                    TextField(
                        "Sound quality, pressing quirks, or favorite listening moments",
                        text: $notes,
                        axis: .vertical
                    )
                    .lineLimit(3...6)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Add Record")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(hasUnsavedChanges)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasUnsavedChanges {
                            isShowingDiscardConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveRecord()
                    }
                    .disabled(!canSave)
                }
            }
            .confirmationDialog(
                "Discard New Record?",
                isPresented: $isShowingDiscardConfirmation,
                titleVisibility: .visible
            ) {
                Button("Discard Record", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("Your unsaved cataloging details will be lost.")
            }
            .sensoryFeedback(.success, trigger: saveTriggerCount)
        }
    }

    private func saveRecord() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedArtist = artist.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, !trimmedArtist.isEmpty else { return }

        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedGenre = genre.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPressing = pressingInfo.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        let newRecord = VinylRecord(
            title: trimmedTitle,
            artist: trimmedArtist,
            year: parsedYear,
            label: trimmedLabel.isEmpty ? "Independent" : trimmedLabel,
            genre: trimmedGenre.isEmpty ? selectedCrate.displayName : trimmedGenre,
            crate: selectedCrate,
            pressingInfo: trimmedPressing.isEmpty ? selectedFormat.displayName : trimmedPressing,
            format: selectedFormat,
            spinCount: 0,
            isFavorite: isFavorite,
            notes: trimmedNotes,
            tracks: SampleCatalog.defaultTracks(for: selectedFormat),
            artworkStyle: artworkStyle,
            paletteIndex: paletteIndex
        )

        store.addRecord(newRecord)
        saveTriggerCount += 1
        dismiss()
    }
}
