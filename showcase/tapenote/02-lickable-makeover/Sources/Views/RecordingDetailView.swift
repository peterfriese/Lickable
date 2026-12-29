import SwiftUI

struct RecordingDetailView: View {
    @Bindable var store: RecordingStore
    let recordingID: UUID
    var onDelete: ((UUID) -> Void)? = nil

    @State private var newMarkerTitle: String = ""
    @State private var showTrimSheet: Bool = false
    @State private var showDeleteConfirmation: Bool = false
    @State private var markerJumpTrigger: Int = 0
    @State private var pinFeedbackTrigger: Int = 0

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.undoManager) private var undoManager

    @ScaledMetric(relativeTo: .footnote) private var markerTimeWidth: CGFloat = 46
    @FocusState private var isMarkerFieldFocused: Bool

    private var recording: FieldRecording? {
        store.recording(withID: recordingID)
    }

    var body: some View {
        Group {
            if let rec = recording {
                List {
                    Section {
                        DetailInstrumentCard(store: store, recording: rec)
                    }
                    chapterMarkersSection(for: rec)
                    notesAndMetadataSection(for: rec)
                    destructiveSection
                }
                .listStyle(.insetGrouped)
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle(rec.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            withAnimation(reduceMotion ? nil : .snappy) {
                                store.togglePin(for: rec.id)
                            }
                            pinFeedbackTrigger += 1
                        } label: {
                            Image(systemName: rec.isPinned ? "pin.fill" : "pin")
                                .contentTransition(.symbolEffect(.replace))
                                .foregroundStyle(rec.isPinned ? TapeNoteStyle.markerTint : .primary)
                        }
                        .accessibilityLabel(rec.isPinned ? "Unpin Recording" : "Pin Recording")
                        .accessibilityHint(rec.isPinned ? "Removes this recording from Pinned" : "Pins this recording to the top of the archive")

                        Button("Edit Recording", systemImage: "slider.horizontal.3") {
                            showTrimSheet = true
                        }
                        .keyboardShortcut("e", modifiers: .command)
                        .accessibilityHint("Opens trim bounds and metadata editor")
                    }
                }
                .sheet(isPresented: $showTrimSheet) {
                    TrimAndEditSheetView(store: store, recording: rec)
                }
                .confirmationDialog(
                    "Delete Recording?",
                    isPresented: $showDeleteConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Delete Recording", role: .destructive) {
                        deleteRecording(rec.id)
                    }
                    Button("Cancel", role: .cancel) {}
                } message: {
                    Text("“\(rec.title)” will be removed from your library. You can undo immediately from the archive.")
                }
                .task(id: recordingID) {
                    store.selectRecording(recordingID)
                }
                .sensoryFeedback(.selection, trigger: markerJumpTrigger)
                .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: pinFeedbackTrigger)
            } else {
                ContentUnavailableView(
                    "Recording Removed",
                    systemImage: "waveform.slash",
                    description: Text("This recording is no longer in your library.")
                )
            }
        }
    }

    // MARK: - Chapter Markers

    private func chapterMarkersSection(for rec: FieldRecording) -> some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let addRowLayout = isAX
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 10))
        let markerRowLayout = isAX
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))

        return Section {
            addRowLayout {
                MarkerPromptField(
                    store: store,
                    recordingID: rec.id,
                    title: $newMarkerTitle,
                    isFocused: $isMarkerFieldFocused,
                    onSubmit: { addNamedMarker(to: rec) }
                )

                Button("Add") {
                    addNamedMarker(to: rec)
                }
                .fontWeight(.semibold)
                .buttonStyle(.borderless)
                .frame(minWidth: 48, minHeight: 44, alignment: isAX ? .leading : .trailing)
                .contentShape(Rectangle())
                .accessibilityLabel("Add chapter marker")
                .accessibilityHint("Bookmarks the current playback position")
            }
            .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }

            if rec.markers.isEmpty {
                Text("Scrub the waveform and add a marker to bookmark key moments.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 680, alignment: .leading)
            } else {
                ForEach(rec.markers) { marker in
                    Button {
                        store.selectRecording(rec.id)
                        store.seek(to: marker.timestamp)
                        markerJumpTrigger += 1
                    } label: {
                        markerRowLayout {
                            Text(TimecodeFormatter.formatCompact(marker.timestamp))
                                .font(.footnote.monospacedDigit().weight(.semibold))
                                .fontDesign(.monospaced)
                                .foregroundStyle(TapeNoteStyle.markerTint)
                                .frame(minWidth: isAX ? nil : markerTimeWidth, alignment: .leading)
                                .fixedSize(horizontal: true, vertical: false)

                            Text(marker.title)
                                .font(.body)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)

                            if !isAX {
                                Spacer(minLength: 4)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(marker.title), at \(TimecodeFormatter.formatAccessible(marker.timestamp))")
                    .accessibilityHint("Jumps playback to this marker")
                    .accessibilityAction(named: "Delete Marker") {
                        store.removeMarker(markerID: marker.id, from: rec.id)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            store.removeMarker(markerID: marker.id, from: rec.id)
                        } label: {
                            Label("Delete Marker", systemImage: "trash")
                        }
                    }
                }
            }
        } header: {
            Text("Chapter Markers")
        }
    }

    // MARK: - Field Notes & Metadata

    private func notesAndMetadataSection(for rec: FieldRecording) -> some View {
        let tagItems = TagDisplayItem.unique(from: rec.tags)

        return Section("Field Notes") {
            if rec.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button("Add Field Notes") {
                    showTrimSheet = true
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .accessibilityHint("Opens editor to write acoustic field notes")
            } else {
                Text(rec.notes)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: 680, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            LabeledContent("Environment") {
                HStack(spacing: 5) {
                    Image(systemName: rec.environment.symbolName)
                        .accessibilityHidden(true)
                    Text(rec.environment.displayName)
                }
                .foregroundStyle(.secondary)
            }

            if !tagItems.isEmpty {
                FlowLayout(spacing: 8, lineSpacing: 6) {
                    ForEach(tagItems) { item in
                        Text("#\(item.label)")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(.tertiarySystemFill), in: Capsule())
                    }
                }
                .padding(.vertical, 2)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Tags: \(tagItems.map(\.label).joined(separator: ", "))")
            }
        }
    }

    // MARK: - Destructive Action

    private var destructiveSection: some View {
        Section {
            Button("Delete Recording", role: .destructive) {
                showDeleteConfirmation = true
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .accessibilityHint("Prompts to remove this recording from your library")
        }
    }

    private func addNamedMarker(to rec: FieldRecording) {
        let currentPos = store.activeRecordingID == rec.id ? store.playbackPosition : 0
        store.selectRecording(rec.id)
        store.addMarker(title: newMarkerTitle, at: currentPos, to: rec.id)
        newMarkerTitle = ""
        isMarkerFieldFocused = false
    }

    private func deleteRecording(_ id: UUID) {
        if let onDelete {
            onDelete(id)
        } else {
            store.deleteRecording(id: id)
            undoManager?.registerUndo(withTarget: store) { targetStore in
                Task { @MainActor in
                    if targetStore.lastDeletedID == id {
                        targetStore.undoLastDelete()
                    }
                }
            }
            undoManager?.setActionName("Delete Recording")
        }
        dismiss()
    }
}

// MARK: - Isolated 120fps Instrument Card Leaf

/// Isolates high-frequency `playbackPosition` updates so only the timecode readout,
/// precision waveform scrubber, and transport deck invalidate during playback.
private struct DetailInstrumentCard: View {
    @Bindable var store: RecordingStore
    let recording: FieldRecording

    @State private var skipFeedbackTrigger: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isActive: Bool {
        store.activeRecordingID == recording.id
    }

    private var isPlayingThisRecording: Bool {
        isActive && store.isPlaying
    }

    private var displayedPosition: TimeInterval {
        isActive ? store.playbackPosition : 0
    }

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let counterLayout = isAX
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        let specLayout = isAX
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))

        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                counterLayout {
                    Text(TimecodeFormatter.formatPrecise(displayedPosition))
                        .font(.title.weight(.semibold).monospacedDigit())
                        .fontDesign(.monospaced)
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .animation(
                            reduceMotion ? nil : .snappy(duration: 0.18),
                            value: Int(displayedPosition)
                        )

                    if !isAX {
                        Spacer(minLength: 8)
                    }

                    Text(TimecodeFormatter.formatPrecise(recording.duration))
                        .font(.callout.monospacedDigit().weight(.medium))
                        .fontDesign(.monospaced)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: !isAX, vertical: true)
                }

                specLayout {
                    Text("\(recording.location) · \(TapeNoteStyle.shortDate(recording.recordedAt))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(isAX ? nil : 1)
                        .fixedSize(horizontal: false, vertical: true)

                    if !isAX {
                        Spacer(minLength: 8)
                    }

                    Text("\(recording.sampleRateHz / 1000) kHz · PCM")
                        .font(.caption.monospacedDigit())
                        .fontDesign(.monospaced)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: !isAX, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(recording.title), \(recording.location)")
            .accessibilityValue("Position \(TimecodeFormatter.formatAccessible(displayedPosition, includeTenths: true)) of \(TimecodeFormatter.formatAccessible(recording.duration, includeTenths: true)), \(recording.sampleRateHz / 1000) kilohertz PCM")

            InteractiveWaveformView(
                samples: recording.waveformSamples,
                duration: recording.duration,
                currentTime: displayedPosition,
                markers: recording.markers
            ) { targetTime in
                store.selectRecording(recording.id)
                store.seek(to: targetTime)
            }

            transportDeck(isAX: isAX)
        }
        .padding(.vertical, 6)
        .sensoryFeedback(.selection, trigger: skipFeedbackTrigger)
    }

    @ViewBuilder
    private func transportDeck(isAX: Bool) -> some View {
        if isAX {
            VStack(spacing: 12) {
                primaryTransportCluster
                    .frame(maxWidth: .infinity)

                HStack(spacing: 12) {
                    playbackSpeedControl(expanded: true)
                    quickMarkerControl(expanded: true)
                }
            }
        } else {
            HStack(spacing: 0) {
                playbackSpeedControl(expanded: false)

                Spacer(minLength: 4)

                primaryTransportCluster

                Spacer(minLength: 4)

                quickMarkerControl(expanded: false)
            }
        }
    }

    private var primaryTransportCluster: some View {
        HStack(spacing: 12) {
            Button("Rewind 15 seconds", systemImage: "gobackward.15") {
                store.selectRecording(recording.id)
                store.skip(by: -15)
                skipFeedbackTrigger += 1
            }
            .labelStyle(.iconOnly)
            .font(.title3)
            .foregroundStyle(.primary)
            .frame(width: 48, height: 48)
            .contentShape(Rectangle())
            .buttonStyle(TactileInstrumentButtonStyle())
            .accessibilityHint("Rewinds playback by 15 seconds")

            Button {
                store.selectRecording(recording.id)
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                    store.togglePlayback()
                }
            } label: {
                Image(systemName: isPlayingThisRecording ? "pause.fill" : "play.fill")
                    .font(.title2.weight(.semibold))
                    .contentTransition(.symbolEffect(.replace))
                    .foregroundStyle(TapeNoteStyle.onAccentForeground(for: colorScheme))
                    .frame(width: 56, height: 56)
                    .background(Color.accentColor, in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(TactileInstrumentButtonStyle())
            .accessibilityLabel(isPlayingThisRecording ? "Pause" : "Play")
            .accessibilityHint(isPlayingThisRecording ? "Pauses this recording" : "Starts playback of this recording")
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: isPlayingThisRecording)

            Button("Forward 15 seconds", systemImage: "goforward.15") {
                store.selectRecording(recording.id)
                store.skip(by: 15)
                skipFeedbackTrigger += 1
            }
            .labelStyle(.iconOnly)
            .font(.title3)
            .foregroundStyle(.primary)
            .frame(width: 48, height: 48)
            .contentShape(Rectangle())
            .buttonStyle(TactileInstrumentButtonStyle())
            .accessibilityHint("Skips playback forward by 15 seconds")
        }
    }

    private func playbackSpeedControl(expanded: Bool) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                store.cyclePlaybackSpeed()
            }
        } label: {
            Text(store.playbackSpeed.label)
                .font(.footnote.monospacedDigit().weight(.semibold))
                .fontDesign(.monospaced)
                .contentTransition(.numericText())
                .foregroundStyle(store.playbackSpeed == .normal ? .primary : Color.accentColor)
                .frame(minWidth: 48, maxWidth: expanded ? .infinity : nil, minHeight: 48)
                .padding(.horizontal, expanded ? 12 : 4)
                .background(Color(.tertiarySystemFill), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(TactileInstrumentButtonStyle())
        .sensoryFeedback(.selection, trigger: store.playbackSpeed)
        .accessibilityLabel("Playback speed")
        .accessibilityValue(store.playbackSpeed.label)
        .accessibilityHint("Cycles playback speed between 0.75× and 2×")
    }

    private func quickMarkerControl(expanded: Bool) -> some View {
        Button {
            store.selectRecording(recording.id)
            store.addMarker(title: "", at: displayedPosition, to: recording.id)
        } label: {
            Group {
                if expanded {
                    Label("Add Marker", systemImage: "flag")
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .padding(.horizontal, 12)
                        .background(Color(.tertiarySystemFill), in: Capsule())
                        .contentShape(Capsule())
                } else {
                    Image(systemName: "flag")
                        .symbolEffect(.bounce, value: reduceMotion ? 0 : recording.markers.count)
                        .frame(width: 48, height: 48)
                        .background(Color(.tertiarySystemFill), in: Circle())
                        .contentShape(Circle())
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(TapeNoteStyle.markerTint)
        }
        .buttonStyle(TactileInstrumentButtonStyle())
        .accessibilityLabel("Add Marker")
        .accessibilityHint("Drops a chapter marker at the current timecode")
        .sensoryFeedback(.impact(flexibility: .solid, intensity: 0.75), trigger: recording.markers.count)
    }
}

/// Tiny leaf view so the marker prompt's live timecode doesn't invalidate the parent list.
private struct MarkerPromptField: View {
    let store: RecordingStore
    let recordingID: UUID
    @Binding var title: String
    var isFocused: FocusState<Bool>.Binding
    let onSubmit: () -> Void

    var body: some View {
        let currentPos = store.activeRecordingID == recordingID ? store.playbackPosition : 0
        TextField(
            "Marker at \(TimecodeFormatter.formatCompact(currentPos))",
            text: $title
        )
        .focused(isFocused)
        .submitLabel(.done)
        .onSubmit(onSubmit)
        .accessibilityLabel("New chapter marker title")
    }
}
