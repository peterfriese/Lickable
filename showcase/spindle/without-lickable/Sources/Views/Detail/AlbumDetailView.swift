import SwiftUI

struct AlbumDetailView: View {
    @Bindable var store: SpindleStore
    let record: VinylRecord

    @Environment(\.dismiss) private var dismiss
    @State private var showingDeleteConfirmation = false
    @State private var showingNotesEditor = false
    @State private var draftNotes = ""
    @State private var recentlyQueued = false

    private var liveRecord: VinylRecord {
        store.record(for: record.id) ?? record
    }

    private var isThisRecordSpinning: Bool {
        store.nowSpinningRecordID == liveRecord.id
    }

    private var isActivelyPlayingThisRecord: Bool {
        isThisRecordSpinning && store.isPlaying
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                heroHeader
                actionButtonsRow
                pressingMetadataGrid
                sideBySideTracklist
                listeningNotesSection
                deleteSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(liveRecord.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy) {
                        store.toggleFavorite(for: liveRecord.id)
                    }
                } label: {
                    Image(systemName: liveRecord.isFavorite ? "heart.fill" : "heart")
                        .foregroundStyle(liveRecord.isFavorite ? Color.accentColor : Color.primary)
                }
                .accessibilityLabel(liveRecord.isFavorite ? "Remove from Favorites" : "Favorite Record")
            }

            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        queueRecord()
                    } label: {
                        Label("Add to Queue", systemImage: "text.badge.plus")
                    }

                    Button {
                        draftNotes = liveRecord.notes
                        showingNotesEditor = true
                    } label: {
                        Label("Edit Listening Notes", systemImage: "square.and.pencil")
                    }

                    Divider()

                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Label("Delete Record", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("More Options")
            }
        }
        .confirmationDialog(
            "Delete \"\(liveRecord.title)\"?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Record", role: .destructive) {
                store.deleteRecord(liveRecord)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the pressing and its listening notes from your Spindle collection.")
        }
        .sheet(isPresented: $showingNotesEditor) {
            notesEditorSheet
        }
    }

    // MARK: - Hero Artwork & Title

    private var heroHeader: some View {
        VStack(spacing: 18) {
            ZStack {
                // Vinyl disc peeking out behind the sleeve
                SpinningVinylDiscView(
                    accentColor: liveRecord.artwork.primaryColor,
                    secondaryColor: liveRecord.artwork.secondaryColor,
                    isSpinning: isActivelyPlayingThisRecord
                )
                .frame(width: 212, height: 212)
                .offset(x: isThisRecordSpinning ? 68 : 48)
                .animation(.spring(duration: 0.45, bounce: 0.25), value: isThisRecordSpinning)

                AlbumArtworkView(record: liveRecord, cornerRadius: 14)
                    .frame(width: 224, height: 224)
                    .offset(x: -24)
                    .shadow(color: .black.opacity(0.22), radius: 16, x: 0, y: 10)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 8)

            VStack(spacing: 6) {
                Text(liveRecord.title)
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)

                Text(liveRecord.artist)
                    .font(.headline.weight(.medium))
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Text(String(liveRecord.year))
                    Text("·")
                    Text(liveRecord.label)
                    Text("·")
                    Text(liveRecord.genre)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Primary Actions

    private var actionButtonsRow: some View {
        HStack(spacing: 12) {
            Button {
                store.playNow(liveRecord)
            } label: {
                Label("Play Now", systemImage: "play.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: 14))

            Button {
                queueRecord()
            } label: {
                Label(
                    recentlyQueued ? "Queued" : "Add to Queue",
                    systemImage: recentlyQueued ? "checkmark" : "text.badge.plus"
                )
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.roundedRectangle(radius: 14))
        }
    }

    private func queueRecord() {
        store.addToQueue(liveRecord)
        withAnimation(.snappy) {
            recentlyQueued = true
        }
        Task {
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(.snappy) {
                recentlyQueued = false
            }
        }
    }

    // MARK: - Pressing Metadata

    private var pressingMetadataGrid: some View {
        let items: [(title: String, value: String, icon: String)] = [
            ("Pressing", liveRecord.pressingInfo, "opticaldisc"),
            ("Format", liveRecord.format.rawValue, "record.circle"),
            ("Crate", liveRecord.crate.rawValue, liveRecord.crate.symbolName),
            ("Spins", "\(liveRecord.spinCount) \(liveRecord.spinCount == 1 ? "spin" : "spins")", "arrow.trianglehead.2.clockwise")
        ]

        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(items, id: \.title) { item in
                HStack(spacing: 10) {
                    Image(systemName: item.icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 24)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title.uppercased())
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.secondary)
                        Text(item.value)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    // MARK: - Side-by-Side Tracklist

    private var sideBySideTracklist: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Tracklist")
                    .font(.headline)
                Spacer()
                Text("\(liveRecord.tracks.count) tracks · \(liveRecord.formattedTotalDuration)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .top, spacing: 10) {
                trackSideColumn(side: .a, tracks: liveRecord.sideATracks)
                trackSideColumn(side: .b, tracks: liveRecord.sideBTracks)
            }
        }
    }

    private func trackSideColumn(side: VinylSide, tracks: [Track]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(side.rawValue.uppercased())
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .foregroundStyle(Color.accentColor)

                Spacer(minLength: 4)

                Text(Track.formatDuration(liveRecord.totalDuration(for: side)))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Divider()

            if tracks.isEmpty {
                Text("No tracks")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(12)
            } else {
                ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                    let isCurrentTrack = isThisRecordSpinning && store.currentTrack?.id == track.id
                    Button {
                        store.playTrack(track, in: liveRecord)
                    } label: {
                        HStack(alignment: .top, spacing: 6) {
                            if isCurrentTrack {
                                Image(systemName: store.isPlaying ? "waveform" : "play.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 14, alignment: .leading)
                                    .padding(.top, 2)
                            } else {
                                Text("\(track.number)")
                                    .font(.caption2.monospacedDigit().weight(.medium))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 14, alignment: .leading)
                                    .padding(.top, 1)
                            }

                            Text(track.title)
                                .font(.caption.weight(isCurrentTrack ? .semibold : .regular))
                                .foregroundStyle(isCurrentTrack ? Color.accentColor : Color.primary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer(minLength: 4)

                            Text(track.formattedDuration)
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .padding(.top, 1)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(isCurrentTrack ? Color.accentColor.opacity(0.09) : Color.clear)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index < tracks.count - 1 {
                        Divider()
                            .padding(.leading, 30)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Listening Notes

    private var listeningNotesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Listening Notes")
                    .font(.headline)
                Spacer()
                Button("Edit") {
                    draftNotes = liveRecord.notes
                    showingNotesEditor = true
                }
                .font(.subheadline.weight(.medium))
            }

            Group {
                if liveRecord.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Add notes about pressing quality, cartridge setup, or favorite listening moments.")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                        .italic()
                } else {
                    Text(liveRecord.notes)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .lineSpacing(3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: - Delete Section

    private var deleteSection: some View {
        Button(role: .destructive) {
            showingDeleteConfirmation = true
        } label: {
            Label("Delete Record from Collection", systemImage: "trash")
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.bordered)
        .tint(.red)
        .buttonBorderShape(.roundedRectangle(radius: 14))
        .padding(.top, 4)
    }

    // MARK: - Notes Editor Sheet

    private var notesEditorSheet: some View {
        NavigationStack {
            Form {
                Section("Personal Listening Notes") {
                    TextEditor(text: $draftNotes)
                        .frame(minHeight: 160)
                }
            }
            .navigationTitle("Listening Notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        showingNotesEditor = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.updateNotes(for: liveRecord.id, notes: draftNotes.trimmingCharacters(in: .whitespacesAndNewlines))
                        showingNotesEditor = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
