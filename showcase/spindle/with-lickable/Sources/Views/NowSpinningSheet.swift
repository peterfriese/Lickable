import SwiftUI

struct NowSpinningSheet: View {
    @Bindable var store: LibraryStore

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingClearQueueConfirmation = false

    var body: some View {
        let queuedEntries = store.resolvedQueue

        NavigationStack {
            List {
                if let record = store.nowSpinningRecord {
                    Section {
                        nowSpinningDeck(record: record)
                            .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
                            .listRowBackground(Color.clear)
                    }
                } else {
                    Section {
                        ContentUnavailableView(
                            "Nothing Spinning",
                            systemImage: "opticaldisc",
                            description: Text("Pick any record from your collection to drop the needle.")
                        )
                    }
                }

                Section {
                    if queuedEntries.isEmpty {
                        ContentUnavailableView {
                            Label("Queue Is Empty", systemImage: "list.bullet")
                        } description: {
                            Text("Add records from your library to line up your next listen.")
                        }
                        .padding(.vertical, 12)
                    } else {
                        ForEach(queuedEntries) { entry in
                            Button {
                                store.playFromQueue(entryID: entry.id)
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    VinylSleeveArtwork(
                                        record: entry.record,
                                        cornerRadius: 6,
                                        showTypography: false
                                    )
                                    .frame(width: 44, height: 44)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(entry.record.title)
                                            .font(.subheadline.weight(.semibold))
                                            .fontDesign(.serif)
                                            .foregroundStyle(.primary)
                                            .lineLimit(2)

                                        Text("\(entry.record.artist) · \(entry.record.format.displayName)")
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1...2)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .accessibilityElement(children: .combine)
                            }
                            .accessibilityLabel("\(entry.record.title) by \(entry.record.artist)")
                            .accessibilityHint("Plays this queued record next")
                        }
                        .onMove(perform: store.moveQueueItems)
                        .onDelete(perform: store.removeQueueItems)
                    }
                } header: {
                    HStack {
                        Text("Up Next")
                        Spacer()
                        if !queuedEntries.isEmpty {
                            Button("Clear") {
                                isShowingClearQueueConfirmation = true
                            }
                            .font(.subheadline)
                            .foregroundStyle(.tint)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Now Spinning")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !queuedEntries.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        EditButton()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .confirmationDialog(
                "Clear Listening Queue?",
                isPresented: $isShowingClearQueueConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear Queue", role: .destructive) {
                    store.clearQueue()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes all upcoming records from your queue.")
            }
        }
    }

    @ViewBuilder
    private func nowSpinningDeck(record: VinylRecord) -> some View {
        let track = store.currentTrack

        VStack(spacing: 18) {
            VinylSleeveArtwork(record: record, cornerRadius: 16)
                .frame(maxWidth: 230)
                .scaleEffect(store.isPlaying || reduceMotion ? 1.0 : 0.96)
                .shadow(color: .black.opacity(store.isPlaying ? 0.22 : 0.12), radius: 16, x: 0, y: 10)
                .animation(reduceMotion ? .default : .spring(duration: 0.35, bounce: 0.15), value: store.isPlaying)

            VStack(spacing: 4) {
                Text(track?.title ?? record.title)
                    .font(.title3.weight(.bold))
                    .fontDesign(.serif)
                    .multilineTextAlignment(.center)

                Text("\(record.title) · \(record.artist)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                if !store.currentTrackPositionLabel.isEmpty {
                    Text("\(store.currentTrackPositionLabel) · \(record.pressingInfo)")
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
            }

            VStack(spacing: 6) {
                ProgressView(value: store.playbackProgress)
                    .tint(.accentColor)

                HStack {
                    Text(TimeFormatting.clockString(from: store.elapsedSeconds))
                        .font(.caption)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text("-\(TimeFormatting.clockString(from: store.remainingSeconds))")
                        .font(.caption)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 28) {
                Button {
                    store.previousTrack()
                } label: {
                    Label("Previous Track", systemImage: "backward.end.fill")
                        .labelStyle(.iconOnly)
                        .font(.title3)
                        .frame(width: 52, height: 52)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)

                Button {
                    store.togglePlayPause()
                } label: {
                    Label(
                        store.isPlaying ? "Pause" : "Play",
                        systemImage: store.isPlaying ? "pause.fill" : "play.fill"
                    )
                    .labelStyle(.iconOnly)
                    .font(.title2)
                    .frame(width: 64, height: 64)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.circle)

                Button {
                    store.nextTrack()
                } label: {
                    Label("Next Track", systemImage: "forward.end.fill")
                        .labelStyle(.iconOnly)
                        .font(.title3)
                        .frame(width: 52, height: 52)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }
}
