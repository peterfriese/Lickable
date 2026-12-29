import SwiftUI

struct NowSpinningSheet: View {
    @Bindable var store: SpindleStore
    @Environment(\.dismiss) private var dismiss

    @State private var isEditingQueue = false
    @State private var showingClearQueueConfirmation = false
    @State private var isDraggingScrubber = false
    @State private var scrubFraction: Double = 0

    var body: some View {
        NavigationStack {
            List {
                if let record = store.nowSpinningRecord {
                    nowSpinningSection(record: record)
                } else {
                    Section {
                        ContentUnavailableView(
                            "Turntable Idle",
                            systemImage: "opticaldisc",
                            description: Text("Select any LP from your crate to start spinning.")
                        )
                        .listRowBackground(Color.clear)
                    }
                }

                queueSection
            }
            .listStyle(.insetGrouped)
            .environment(\.editMode, .constant(isEditingQueue ? .active : .inactive))
            .navigationTitle("Now Spinning")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !store.queuedItems.isEmpty {
                        Button(isEditingQueue ? "Done Reordering" : "Reorder") {
                            withAnimation {
                                isEditingQueue.toggle()
                            }
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .confirmationDialog(
                "Clear Listening Queue?",
                isPresented: $showingClearQueueConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear Queue", role: .destructive) {
                    withAnimation {
                        store.clearQueue()
                        isEditingQueue = false
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes all upcoming records from your listening queue.")
            }
        }
        .presentationDragIndicator(.visible)
    }

    // MARK: - Now Spinning Player Section

    private func nowSpinningSection(record: VinylRecord) -> some View {
        let track = store.currentTrack
        let ordered = record.orderedTracks
        let trackPosition: String = {
            guard let track, let idx = ordered.firstIndex(where: { $0.id == track.id }) else {
                return "Side A"
            }
            return "\(track.side.rawValue) · Track \(idx + 1) of \(ordered.count)"
        }()

        return Section {
            VStack(spacing: 20) {
                // Turntable Sleeve + Spinning Disc
                ZStack {
                    SpinningVinylDiscView(
                        accentColor: record.artwork.primaryColor,
                        secondaryColor: record.artwork.secondaryColor,
                        isSpinning: store.isPlaying
                    )
                    .frame(width: 176, height: 176)
                    .offset(x: 56)

                    AlbumArtworkView(record: record, cornerRadius: 12)
                        .frame(width: 184, height: 184)
                        .offset(x: -20)
                        .shadow(color: .black.opacity(0.22), radius: 14, x: 0, y: 8)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 6)

                // Track & Album Details
                VStack(spacing: 4) {
                    Text(trackPosition.uppercased())
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(Color.accentColor)

                    Text(track?.title ?? record.title)
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)

                    Text("\(record.title) · \(record.artist)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                // Scrubber & Time Labels
                VStack(spacing: 4) {
                    Slider(
                        value: Binding(
                            get: { isDraggingScrubber ? scrubFraction : store.currentTrackProgress },
                            set: { newValue in
                                scrubFraction = newValue
                                store.seek(to: newValue)
                            }
                        ),
                        in: 0...1
                    ) { editing in
                        isDraggingScrubber = editing
                        if editing {
                            scrubFraction = store.currentTrackProgress
                        }
                    }
                    .tint(Color.accentColor)

                    HStack {
                        Text(Track.formatDuration(Int(store.elapsedSeconds)))
                        Spacer()
                        Text(track?.formattedDuration ?? "0:00")
                    }
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                }

                // Transport Controls
                GlassEffectContainer(spacing: 20) {
                    HStack(spacing: 22) {
                        Button {
                            store.previousTrack()
                        } label: {
                            Image(systemName: "backward.fill")
                                .font(.title3.weight(.semibold))
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                        .accessibilityLabel("Previous Track")

                        Button {
                            store.togglePlayPause()
                        } label: {
                            Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                                .font(.title2.weight(.bold))
                                .frame(width: 58, height: 58)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Color.accentColor)
                        .buttonBorderShape(.circle)
                        .accessibilityLabel(store.isPlaying ? "Pause" : "Play")

                        Button {
                            store.nextTrack()
                        } label: {
                            Image(systemName: "forward.fill")
                                .font(.title3.weight(.semibold))
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.circle)
                        .accessibilityLabel("Next Track")
                    }
                }
                .padding(.bottom, 4)
            }
            .padding(.vertical, 8)
            .listRowBackground(Color(.secondarySystemGroupedBackground))
        }
    }

    // MARK: - Listening Queue Section

    private var queueSection: some View {
        let items = store.queuedItems

        return Section {
            if items.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "music.note.list")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                    Text("Queue Is Empty")
                        .font(.subheadline.weight(.semibold))
                    Text("Tap \"Add to Queue\" on any album to stack your next spin.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                ForEach(items, id: \.entry.id) { item in
                    Button {
                        if !isEditingQueue {
                            store.playFromQueue(item.entry)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            AlbumArtworkView(record: item.record, cornerRadius: 7)
                                .frame(width: 46, height: 46)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.record.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)

                                Text("\(item.record.artist) · \(String(item.record.year))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)

                                Text(item.record.pressingInfo)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .lineLimit(1)
                            }

                            Spacer(minLength: 4)

                            if !isEditingQueue {
                                Text(item.record.formattedTotalDuration)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .onMove { source, destination in
                    store.moveQueueEntries(from: source, to: destination)
                }
                .onDelete { offsets in
                    store.removeFromQueue(at: offsets)
                }
            }
        } header: {
            HStack {
                Text("Up Next · \(items.count) \(items.count == 1 ? "Record" : "Records")")
                Spacer()
                if !items.isEmpty {
                    Button("Clear") {
                        showingClearQueueConfirmation = true
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.red)
                    .textCase(nil)
                }
            }
        } footer: {
            if !items.isEmpty {
                Text("Tap a queued LP to spin it immediately, swipe to remove, or tap Reorder to rearrange your stack.")
            }
        }
    }
}
