import SwiftUI

struct AlbumDetailView: View {
    let recordID: UUID
    @Bindable var store: LibraryStore

    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var isShowingDeleteConfirmation = false

    var body: some View {
        if let record = store.record(for: recordID) {
            let sideATracks = record.sideATracks
            let sideBTracks = record.sideBTracks

            List {
                Section {
                    heroHeader(for: record)
                        .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
                        .listRowBackground(Color.clear)
                }

                if !sideATracks.isEmpty {
                    Section("Side A") {
                        ForEach(sideATracks) { track in
                            trackRow(track: track, record: record)
                        }
                    }
                }

                if !sideBTracks.isEmpty {
                    Section("Side B") {
                        ForEach(sideBTracks) { track in
                            trackRow(track: track, record: record)
                        }
                    }
                }

                if !record.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section("Listening Notes") {
                        Text(record.notes)
                            .font(.body)
                            .foregroundStyle(.primary)
                            .padding(.vertical, 4)
                    }
                }

                Section("Pressing Details") {
                    LabeledContent("Label", value: record.label)
                    LabeledContent("Released") {
                        Text(String(record.year))
                            .monospacedDigit()
                    }
                    LabeledContent("Genre", value: record.genre)
                    LabeledContent("Format", value: record.format.displayName)
                    LabeledContent("Pressing", value: record.pressingInfo)
                    LabeledContent("Crate", value: record.crate.displayName)
                    LabeledContent("Spins") {
                        Text("\(record.spinCount)")
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(record.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        withAnimation(reduceMotion ? .default : .snappy) {
                            store.toggleFavorite(recordID: record.id)
                        }
                    } label: {
                        Label(
                            record.isFavorite ? "Remove from Favorites" : "Favorite",
                            systemImage: record.isFavorite ? "heart.fill" : "heart"
                        )
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            store.addToQueue(record)
                        } label: {
                            Label("Add to Queue", systemImage: "text.badge.plus")
                        }

                        Divider()

                        Button(role: .destructive) {
                            isShowingDeleteConfirmation = true
                        } label: {
                            Label("Delete Record", systemImage: "trash")
                        }
                    } label: {
                        Label("More Options", systemImage: "ellipsis")
                    }
                }
            }
            .confirmationDialog(
                "Delete \"\(record.title)\"?",
                isPresented: $isShowingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Record", role: .destructive) {
                    store.deleteRecord(id: record.id)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes the record and its listening notes from your Spindle collection.")
            }
        } else {
            ContentUnavailableView(
                "Record Unavailable",
                systemImage: "opticaldisc",
                description: Text("This record is no longer in your collection.")
            )
        }
    }

    @ViewBuilder
    private func heroHeader(for record: VinylRecord) -> some View {
        let headerLayout = horizontalSizeClass == .regular
            ? AnyLayout(HStackLayout(alignment: .center, spacing: 24))
            : AnyLayout(VStackLayout(alignment: .center, spacing: 18))

        headerLayout {
            VinylSleeveArtwork(record: record, cornerRadius: 14)
                .frame(maxWidth: horizontalSizeClass == .regular ? 220 : 256)
                .shadow(color: .black.opacity(0.18), radius: 14, x: 0, y: 8)

            VStack(
                alignment: horizontalSizeClass == .regular ? .leading : .center,
                spacing: 8
            ) {
                Text(record.title)
                    .font(.title2.weight(.bold))
                    .fontDesign(.serif)
                    .multilineTextAlignment(horizontalSizeClass == .regular ? .leading : .center)

                Text(record.artist)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(horizontalSizeClass == .regular ? .leading : .center)

                Text("\(String(record.year)) · \(record.label) · \(record.crate.displayName)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(horizontalSizeClass == .regular ? .leading : .center)

                HStack(spacing: 12) {
                    Text(record.pressingInfo)
                        .font(.footnote)
                        .foregroundStyle(.tertiary)

                    Text("·")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)

                    Text(record.spinCountLabel)
                        .font(.footnote.weight(.medium))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 12) {
                    Button {
                        store.playNow(record)
                    } label: {
                        Label("Play Now", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)

                    Button {
                        store.addToQueue(record)
                    } label: {
                        Label("Add to Queue", systemImage: "text.badge.plus")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                }
                .padding(.top, 8)
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func trackRow(track: Track, record: VinylRecord) -> some View {
        let isCurrentTrack = store.nowSpinningRecordID == record.id
            && store.currentTrack?.id == track.id
        let trackIndex = record.tracks.firstIndex(where: { $0.id == track.id }) ?? 0

        Button {
            store.playNow(record, trackIndex: trackIndex)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Group {
                    if isCurrentTrack && store.isPlaying {
                        Image(systemName: "waveform")
                            .font(.subheadline)
                            .foregroundStyle(.tint)
                    } else {
                        Text("\(track.number)")
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(isCurrentTrack ? Color.accentColor : Color.secondary)
                    }
                }
                .frame(width: 24, alignment: .leading)

                Text(track.title)
                    .font(.body.weight(isCurrentTrack ? .semibold : .regular))
                    .foregroundStyle(isCurrentTrack ? Color.accentColor : Color.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(track.formattedDuration)
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
        .accessibilityLabel("\(track.side.rawValue), track \(track.number), \(track.title), \(track.formattedDuration)")
    }
}
