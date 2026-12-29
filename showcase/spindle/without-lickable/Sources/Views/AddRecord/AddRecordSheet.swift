import SwiftUI

struct AddRecordSheet: View {
    @Bindable var store: SpindleStore
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var artist = ""
    @State private var yearText = "2024"
    @State private var label = ""
    @State private var genre = ""
    @State private var crate: Crate = .lateNightJazz
    @State private var format: PressingFormat = .lp12
    @State private var pressingInfo = ""
    @State private var notes = ""
    @State private var selectedMotif: ArtworkMotif = .blueNoteSplit
    @State private var selectedPaletteIndex = 0
    @State private var showingDiscardConfirmation = false

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedArtist: String {
        artist.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var parsedYear: Int {
        if let parsed = Int(yearText.trimmingCharacters(in: .whitespacesAndNewlines)),
           (1900...2100).contains(parsed) {
            return parsed
        }
        return 2024
    }

    private var canSave: Bool {
        !trimmedTitle.isEmpty && !trimmedArtist.isEmpty
    }

    private var hasUnsavedChanges: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !artist.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || yearText != "2024"
            || !label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !genre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || crate != .lateNightJazz
            || format != .lp12
            || !pressingInfo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var previewArtworkSpec: ArtworkSpec {
        ArtworkSpec.generated(
            for: trimmedTitle.isEmpty ? "Untitled Pressing" : trimmedTitle,
            artist: trimmedArtist.isEmpty ? "Artist" : trimmedArtist,
            crate: crate,
            year: parsedYear,
            motif: selectedMotif,
            paletteIndex: selectedPaletteIndex
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                sleevePreviewSection
                albumDetailsSection
                crateAndPressingSection
                notesSection
            }
            .navigationTitle("Add Record")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(hasUnsavedChanges)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasUnsavedChanges {
                            showingDiscardConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveRecord()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
            .confirmationDialog(
                "Discard New Record?",
                isPresented: $showingDiscardConfirmation,
                titleVisibility: .visible
            ) {
                Button("Discard Changes", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("Your unsaved vinyl entry will be lost.")
            }
        }
    }

    // MARK: - Live Sleeve Preview

    private var sleevePreviewSection: some View {
        Section {
            VStack(spacing: 14) {
                AlbumArtworkView(
                    title: trimmedTitle.isEmpty ? "Untitled Pressing" : trimmedTitle,
                    artist: trimmedArtist.isEmpty ? "Artist Name" : trimmedArtist,
                    year: parsedYear,
                    label: label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Independent" : label,
                    spec: previewArtworkSpec,
                    cornerRadius: 12
                )
                .frame(width: 156, height: 156)
                .shadow(color: .black.opacity(0.16), radius: 10, x: 0, y: 6)

                Picker("Sleeve Motif", selection: $selectedMotif) {
                    ForEach(ArtworkMotif.allCases) { motif in
                        Text(motif.rawValue).tag(motif)
                    }
                }
                .pickerStyle(.menu)

                // Palette swatches
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(ArtworkSpec.curatedPalettes.enumerated()), id: \.offset) { index, palette in
                            Button {
                                withAnimation(.snappy) {
                                    selectedPaletteIndex = index
                                }
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(Color(hex: palette.bg))
                                        .frame(width: 30, height: 30)
                                    Circle()
                                        .fill(Color(hex: palette.primary))
                                        .frame(width: 14, height: 14)
                                }
                                .overlay {
                                    Circle()
                                        .strokeBorder(
                                            selectedPaletteIndex == index ? Color.accentColor : Color.primary.opacity(0.18),
                                            lineWidth: selectedPaletteIndex == index ? 2.5 : 1
                                        )
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(palette.name)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        } header: {
            Text("Sleeve Preview")
        }
    }

    // MARK: - Album Details

    private var albumDetailsSection: some View {
        Section("Album Details") {
            TextField("Album Title", text: $title)
                .textInputAutocapitalization(.words)

            TextField("Artist", text: $artist)
                .textInputAutocapitalization(.words)

            HStack {
                Text("Release Year")
                Spacer()
                TextField("Year", text: $yearText)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 84)
            }

            TextField("Record Label (e.g. Blue Note)", text: $label)
                .textInputAutocapitalization(.words)

            TextField("Genre (e.g. Modal Jazz)", text: $genre)
                .textInputAutocapitalization(.words)
        }
    }

    // MARK: - Crate & Pressing

    private var crateAndPressingSection: some View {
        Section("Crate & Pressing") {
            Picker("Crate", selection: $crate) {
                ForEach(Crate.allCases) { item in
                    Label(item.rawValue, systemImage: item.symbolName).tag(item)
                }
            }

            Picker("Format", selection: $format) {
                ForEach(PressingFormat.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)

            TextField("Pressing Info (e.g. 180g Gatefold · Japan Press)", text: $pressingInfo)
                .textInputAutocapitalization(.words)
        }
    }

    // MARK: - Listening Notes

    private var notesSection: some View {
        Section("Listening Notes") {
            TextEditor(text: $notes)
                .frame(minHeight: 96)
        }
    }

    // MARK: - Save

    private func saveRecord() {
        let finalLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalGenre = genre.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalPressing = pressingInfo.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)

        let record = VinylRecord(
            title: trimmedTitle,
            artist: trimmedArtist,
            year: parsedYear,
            label: finalLabel.isEmpty ? "Independent" : finalLabel,
            genre: finalGenre.isEmpty ? crate.shortName : finalGenre,
            crate: crate,
            format: format,
            pressingInfo: finalPressing.isEmpty ? format.defaultPressingDetails : finalPressing,
            spinCount: 0,
            isFavorite: false,
            notes: finalNotes,
            tracks: VinylRecord.defaultTracks(for: format),
            artwork: previewArtworkSpec
        )

        store.addRecord(record)
        dismiss()
    }
}
