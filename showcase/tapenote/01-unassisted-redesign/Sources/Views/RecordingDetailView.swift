import SwiftUI

struct RecordingDetailView: View {
    @Bindable var store: RecordingStore
    let recordingID: UUID

    @State private var newMarkerTitle: String = ""
    @State private var showTrimSheet: Bool = false
    @State private var hapticImpactTrigger: Int = 0
    @State private var hapticSelectionTrigger: Int = 0
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isMarkerFieldFocused: Bool

    private var recording: FieldRecording? {
        store.recording(withID: recordingID)
    }

    private var isActive: Bool {
        store.activeRecordingID == recordingID
    }

    private var displayedPosition: TimeInterval {
        isActive ? store.playbackPosition : 0
    }

    /// The chapter marker currently enclosing the playhead, if any.
    private func activeMarkerID(in rec: FieldRecording) -> UUID? {
        rec.markers.last(where: { $0.timestamp <= displayedPosition + 0.25 })?.id
    }

    var body: some View {
        Group {
            if let rec = recording {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        editorialHeader(for: rec)
                        playbackInstrumentDeck(for: rec)
                        chapterMarkersSection(for: rec)
                        fieldNotesSection(for: rec)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
                .scrollDismissesKeyboard(.interactively)
                .background(TapeNoteTheme.canvas.ignoresSafeArea())
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            withAnimation(.snappy(duration: 0.22)) {
                                store.togglePin(for: rec.id)
                            }
                            hapticSelectionTrigger += 1
                        } label: {
                            Image(systemName: rec.isPinned ? "pin.fill" : "pin")
                                .foregroundStyle(rec.isPinned ? TapeNoteTheme.amber : .primary)
                        }
                        .accessibilityLabel(rec.isPinned ? "Unpin recording" : "Pin recording")

                        Button {
                            showTrimSheet = true
                        } label: {
                            Image(systemName: "scissors")
                        }
                        .accessibilityLabel("Trim and edit recording")

                        Menu {
                            Button {
                                showTrimSheet = true
                            } label: {
                                Label("Trim & Edit", systemImage: "scissors")
                            }

                            Button {
                                withAnimation(.snappy(duration: 0.22)) {
                                    store.togglePin(for: rec.id)
                                }
                            } label: {
                                Label(
                                    rec.isPinned ? "Unpin Recording" : "Pin Recording",
                                    systemImage: rec.isPinned ? "pin.slash" : "pin"
                                )
                            }

                            Divider()

                            Button(role: .destructive) {
                                store.deleteRecording(id: rec.id)
                                dismiss()
                            } label: {
                                Label("Delete Recording", systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                        .accessibilityLabel("More actions")
                    }

                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") {
                            isMarkerFieldFocused = false
                        }
                        .fontWeight(.semibold)
                    }
                }
                .sheet(isPresented: $showTrimSheet) {
                    TrimAndEditSheetView(store: store, recording: rec)
                }
                .onAppear {
                    store.selectRecording(rec.id)
                }
                .sensoryFeedback(.impact(weight: .light), trigger: hapticImpactTrigger)
                .sensoryFeedback(.selection, trigger: hapticSelectionTrigger)
            } else {
                ContentUnavailableView(
                    "Recording Removed",
                    systemImage: "waveform.slash",
                    description: Text("This field recording is no longer in your library.")
                )
            }
        }
    }

    // MARK: - Editorial Header

    private func editorialHeader(for rec: FieldRecording) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Label(rec.environment.displayName.uppercased(), systemImage: rec.environment.symbolName)
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .foregroundStyle(rec.environment.inkColor)

                Text("·")
                    .foregroundStyle(.quaternary)

                Text("\(TapeNoteTheme.formatSampleRate(rec.sampleRateHz)) PCM")
                    .font(.caption2.monospacedDigit().weight(.medium))
                    .foregroundStyle(.secondary)

                if rec.isPinned {
                    Text("·")
                        .foregroundStyle(.quaternary)
                    Label("PINNED", systemImage: "pin.fill")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.6)
                        .foregroundStyle(TapeNoteTheme.amber)
                }
            }

            Text(rec.title)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                Text(rec.location)
                Text("·")
                    .foregroundStyle(.quaternary)
                Text(rec.recordedAt.formatted(date: .abbreviated, time: .shortened))
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 4)
    }

    // MARK: - Playback Instrument Deck

    private func playbackInstrumentDeck(for rec: FieldRecording) -> some View {
        VStack(spacing: 20) {
            // Precision Timecode Readout
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TIMECODE")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(.tertiary)

                    Text(TimecodeFormatter.formatPrecise(displayedPosition))
                        .font(.system(size: 38, weight: .light, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(TapeNoteTheme.formatRemaining(displayedPosition, total: rec.duration))
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)

                    Text("of \(TimecodeFormatter.formatPrecise(rec.duration))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.tertiary)
                }
            }

            // Precision Interactive Waveform Scrubber
            InteractiveWaveformView(
                samples: rec.waveformSamples,
                duration: rec.duration,
                currentTime: displayedPosition,
                markers: rec.markers
            ) { targetTime in
                store.selectRecording(rec.id)
                store.seek(to: targetTime)
            }

            Divider()
                .opacity(0.45)

            // Balanced 5-Control Tactile Transport Bar
            HStack(spacing: 0) {
                // Playback Speed
                Button {
                    store.cyclePlaybackSpeed()
                    hapticSelectionTrigger += 1
                } label: {
                    Text(store.playbackSpeed.label)
                        .font(.footnote.monospacedDigit().weight(.semibold))
                        .foregroundStyle(store.playbackSpeed == .normal ? .primary : TapeNoteTheme.vermilion)
                        .frame(width: 54, height: 36)
                        .background(
                            store.playbackSpeed == .normal
                                ? TapeNoteTheme.subtleFill
                                : TapeNoteTheme.vermilion.opacity(0.14),
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Playback speed \(store.playbackSpeed.label)")
                .accessibilityHint("Tap to cycle playback speed")

                Spacer()

                // Skip -15s
                Button {
                    store.selectRecording(rec.id)
                    store.skip(by: -15)
                    hapticSelectionTrigger += 1
                } label: {
                    Image(systemName: "gobackward.15")
                        .font(.title2.weight(.regular))
                        .foregroundStyle(.primary)
                        .frame(width: 48, height: 48)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Skip backward 15 seconds")

                Spacer()

                // Primary Play / Pause
                Button {
                    store.selectRecording(rec.id)
                    store.togglePlayback()
                    hapticImpactTrigger += 1
                } label: {
                    Image(systemName: (isActive && store.isPlaying) ? "pause.fill" : "play.fill")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 60, height: 60)
                        .background(TapeNoteTheme.vermilion, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel((isActive && store.isPlaying) ? "Pause playback" : "Play recording")

                Spacer()

                // Skip +15s
                Button {
                    store.selectRecording(rec.id)
                    store.skip(by: 15)
                    hapticSelectionTrigger += 1
                } label: {
                    Image(systemName: "goforward.15")
                        .font(.title2.weight(.regular))
                        .foregroundStyle(.primary)
                        .frame(width: 48, height: 48)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Skip forward 15 seconds")

                Spacer()

                // Quick Drop Marker
                Button {
                    withAnimation(.snappy(duration: 0.24)) {
                        store.selectRecording(rec.id)
                        store.addMarker(title: "", at: displayedPosition, to: rec.id)
                    }
                    hapticImpactTrigger += 1
                } label: {
                    Image(systemName: "bookmark.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(TapeNoteTheme.amber)
                        .frame(width: 54, height: 36)
                        .background(TapeNoteTheme.amber.opacity(0.14), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Drop chapter marker at \(TimecodeFormatter.formatCompact(displayedPosition))")
            }
        }
        .padding(20)
        .background(TapeNoteTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TapeNoteTheme.hairline.opacity(0.22), lineWidth: 0.5)
        )
    }

    // MARK: - Chapter Markers Section

    private func chapterMarkersSection(for rec: FieldRecording) -> some View {
        let currentChapterID = activeMarkerID(in: rec)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Chapter Markers")
                    .font(.headline)
                    .foregroundStyle(.primary)

                if !rec.markers.isEmpty {
                    Text("\(rec.markers.count)")
                        .font(.caption.monospacedDigit().weight(.medium))
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                Text("Playhead \(TimecodeFormatter.formatCompact(displayedPosition))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                // Inline composer row
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.fill")
                        .font(.body)
                        .foregroundStyle(TapeNoteTheme.amber)

                    TextField("Add marker at \(TimecodeFormatter.formatCompact(displayedPosition))…", text: $newMarkerTitle)
                        .font(.subheadline)
                        .focused($isMarkerFieldFocused)
                        .submitLabel(.done)
                        .onSubmit {
                            addMarkerFromField(for: rec)
                        }

                    Button("Add") {
                        addMarkerFromField(for: rec)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(TapeNoteTheme.vermilion)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)

                if rec.markers.isEmpty {
                    Divider().padding(.leading, 16)
                    Text("Scrub the waveform and drop markers to index acoustic moments.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                } else {
                    ForEach(rec.markers) { marker in
                        let isCurrent = marker.id == currentChapterID
                        Divider().padding(.leading, 16)

                        HStack(spacing: 12) {
                            Button {
                                store.selectRecording(rec.id)
                                store.seek(to: marker.timestamp)
                                hapticSelectionTrigger += 1
                            } label: {
                                HStack(spacing: 12) {
                                    Text(TimecodeFormatter.formatCompact(marker.timestamp))
                                        .font(.caption.monospacedDigit().weight(.semibold))
                                        .foregroundStyle(isCurrent ? .white : TapeNoteTheme.amber)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(
                                            isCurrent
                                                ? TapeNoteTheme.amber
                                                : TapeNoteTheme.amber.opacity(0.14),
                                            in: Capsule()
                                        )

                                    Text(marker.title)
                                        .font(.subheadline.weight(isCurrent ? .semibold : .regular))
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)

                                    Spacer(minLength: 4)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Button(role: .destructive) {
                                withAnimation(.snappy(duration: 0.22)) {
                                    store.removeMarker(markerID: marker.id, from: rec.id)
                                }
                                hapticSelectionTrigger += 1
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.body)
                                    .symbolRenderingMode(.hierarchical)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 30, height: 30)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove marker \(marker.title)")
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                    }
                }
            }
            .background(TapeNoteTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(TapeNoteTheme.hairline.opacity(0.22), lineWidth: 0.5)
            )
        }
    }

    // MARK: - Field Notes & Tags Section

    private func fieldNotesSection(for rec: FieldRecording) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Field Notes")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Button("Trim & Edit") {
                    showTrimSheet = true
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(TapeNoteTheme.vermilion)
            }
            .padding(.horizontal, 4)

            VStack(alignment: .leading, spacing: 14) {
                if rec.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("No field notes yet. Tap Trim & Edit to capture microphone placement, weather, or acoustic reflections.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text(rec.notes)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if !rec.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(rec.tags, id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(TapeNoteTheme.subtleFill, in: Capsule())
                            }
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TapeNoteTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(TapeNoteTheme.hairline.opacity(0.22), lineWidth: 0.5)
            )
        }
    }

    private func addMarkerFromField(for rec: FieldRecording) {
        withAnimation(.snappy(duration: 0.24)) {
            store.selectRecording(rec.id)
            store.addMarker(title: newMarkerTitle, at: displayedPosition, to: rec.id)
        }
        newMarkerTitle = ""
        isMarkerFieldFocused = false
        hapticImpactTrigger += 1
    }
}
