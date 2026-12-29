import SwiftUI

struct ContentView: View {
    @Bindable var store: RecordingStore

    @State private var selectedRecordingID: UUID?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var showRecordingSheet: Bool = false
    @State private var showUndoBanner: Bool = false
    @State private var pinFeedbackTrigger: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.undoManager) private var undoManager

    private var effectiveDetailID: UUID? {
        if let selectedRecordingID, store.recording(withID: selectedRecordingID) != nil {
            return selectedRecordingID
        }
        if horizontalSizeClass == .regular,
           let activeID = store.activeRecordingID,
           store.recording(withID: activeID) != nil {
            return activeID
        }
        return nil
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            archiveColumn
        } detail: {
            if let detailID = effectiveDetailID {
                RecordingDetailView(
                    store: store,
                    recordingID: detailID,
                    onDelete: { deletedID in
                        performDelete(id: deletedID)
                    }
                )
            } else {
                ContentUnavailableView(
                    "Select a Recording",
                    systemImage: "waveform",
                    description: Text("Choose a field tape from your library to scrub its waveform, add chapter markers, or edit notes.")
                )
            }
        }
        .sheet(isPresented: $showRecordingSheet) {
            RecordingSheetView(store: store)
        }
        .onChange(of: store.deleteRevision) { _, _ in
            guard store.canUndoDelete else { return }
            withAnimation(reduceMotion ? nil : .snappy) {
                showUndoBanner = true
            }
        }
        .onChange(of: store.canUndoDelete) { _, canUndo in
            if !canUndo {
                withAnimation(reduceMotion ? nil : .snappy) {
                    showUndoBanner = false
                }
            }
        }
        .onChange(of: selectedRecordingID) { _, newID in
            if let newID {
                store.selectRecording(newID)
            }
        }
        .task(id: store.isPlaying) {
            guard store.isPlaying else { return }
            while !Task.isCancelled && store.isPlaying {
                try? await Task.sleep(for: .milliseconds(50))
                guard !Task.isCancelled && store.isPlaying else { break }
                store.advancePlayback(by: 0.05)
            }
        }
        .sensoryFeedback(.selection, trigger: store.selectedEnvironment)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: pinFeedbackTrigger)
    }

    // MARK: - Archive Column

    private var archiveColumn: some View {
        let filtered = store.filteredRecordings
        let pinned = filtered.filter(\.isPinned)
        let unpinned = filtered.filter { !$0.isPinned }
        let subtitle = subtitleText(filtered: filtered)

        return Group {
            if store.recordings.isEmpty {
                ContentUnavailableView {
                    Label("No Recordings", systemImage: "waveform")
                } description: {
                    Text("Capture your first field tape to start your acoustic journal.")
                } actions: {
                    Button("Start Recording") {
                        showRecordingSheet = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else if filtered.isEmpty {
                emptyFilteredState
            } else {
                recordingList(pinned: pinned, unpinned: unpinned)
            }
        }
        .navigationTitle("TapeNote")
        .navigationSubtitle(subtitle)
        .searchable(
            text: $store.searchQuery,
            placement: .navigationBarDrawer(displayMode: .automatic),
            prompt: "Search titles, locations, notes, or tags"
        )
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                environmentFilterMenu
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            LiquidGlassTransportDock(
                store: store,
                showUndoBanner: $showUndoBanner,
                onSelectRecording: { id in
                    selectedRecordingID = id
                },
                onOpenRecorder: {
                    showRecordingSheet = true
                },
                onUndoDelete: {
                    performUndoDelete()
                }
            )
        }
    }

    private func subtitleText(filtered: [FieldRecording]) -> String {
        let count = filtered.count
        if let env = store.selectedEnvironment {
            return "\(count) \(env.displayName) · \(formattedTotalDuration(for: filtered))"
        }
        return "\(count) Recordings · \(formattedTotalDuration(for: store.recordings))"
    }

    // MARK: - Canonical Grouped List

    private func recordingList(
        pinned: [FieldRecording],
        unpinned: [FieldRecording]
    ) -> some View {
        List(selection: $selectedRecordingID) {
            if !pinned.isEmpty {
                Section("Pinned") {
                    ForEach(pinned) { recording in
                        recordingRowLink(for: recording)
                    }
                }
            }

            if !unpinned.isEmpty {
                Section(pinned.isEmpty ? "Recordings" : "All Recordings") {
                    ForEach(unpinned) { recording in
                        recordingRowLink(for: recording)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.interactively)
    }

    @ViewBuilder
    private func recordingRowLink(for recording: FieldRecording) -> some View {
        let isActive = store.activeRecordingID == recording.id
        let isPlaying = isActive && store.isPlaying

        NavigationLink(value: recording.id) {
            RecordingRowView(
                store: store,
                recording: recording,
                isActive: isActive,
                isPlaying: isPlaying
            )
        }
        .accessibilityAction(named: isPlaying ? "Pause" : "Play") {
            store.selectRecording(recording.id)
            store.togglePlayback()
        }
        .accessibilityAction(named: recording.isPinned ? "Unpin Recording" : "Pin Recording") {
            togglePinWithFeedback(recording.id)
        }
        .accessibilityAction(named: "Delete Recording") {
            performDelete(id: recording.id)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                togglePinWithFeedback(recording.id)
            } label: {
                Label(
                    recording.isPinned ? "Unpin" : "Pin",
                    systemImage: recording.isPinned ? "pin.slash" : "pin"
                )
            }
            .tint(TapeNoteStyle.markerTint)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                performDelete(id: recording.id)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .contextMenu {
            Button {
                store.selectRecording(recording.id)
                if !isPlaying {
                    store.togglePlayback()
                }
            } label: {
                Label(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause" : "play")
            }

            Button {
                togglePinWithFeedback(recording.id)
            } label: {
                Label(
                    recording.isPinned ? "Unpin Recording" : "Pin Recording",
                    systemImage: recording.isPinned ? "pin.slash" : "pin"
                )
            }

            Divider()

            Button(role: .destructive) {
                performDelete(id: recording.id)
            } label: {
                Label("Delete Recording", systemImage: "trash")
            }
        }
    }

    private func togglePinWithFeedback(_ id: UUID) {
        withAnimation(reduceMotion ? nil : .snappy) {
            store.togglePin(for: id)
        }
        pinFeedbackTrigger += 1
    }

    // MARK: - Filter Menu

    private var environmentFilterMenu: some View {
        Menu {
            Button {
                withAnimation(reduceMotion ? nil : .snappy) {
                    store.selectedEnvironment = nil
                }
            } label: {
                if store.selectedEnvironment == nil {
                    Label("All Environments", systemImage: "checkmark")
                } else {
                    Text("All Environments")
                }
            }

            Divider()

            ForEach(AcousticEnvironment.allCases) { env in
                Button {
                    withAnimation(reduceMotion ? nil : .snappy) {
                        store.selectedEnvironment = env
                    }
                } label: {
                    if store.selectedEnvironment == env {
                        Label(env.displayName, systemImage: "checkmark")
                    } else {
                        Label(env.displayName, systemImage: env.symbolName)
                    }
                }
            }
        } label: {
            Label(
                store.selectedEnvironment?.displayName ?? "Filter",
                systemImage: "line.3.horizontal.decrease"
            )
        }
        .tint(store.selectedEnvironment != nil ? Color.accentColor : nil)
        .accessibilityLabel("Filter by environment")
        .accessibilityValue(store.selectedEnvironment?.displayName ?? "All Environments")
        .accessibilityHint("Filters the library by acoustic environment")
    }

    // MARK: - Empty States

    @ViewBuilder
    private var emptyFilteredState: some View {
        if !store.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ContentUnavailableView.search(text: store.searchQuery)
        } else if let env = store.selectedEnvironment {
            ContentUnavailableView {
                Label("No \(env.displayName) Recordings", systemImage: env.symbolName)
            } description: {
                Text("Recordings captured in \(env.displayName.lowercased()) environments appear here.")
            } actions: {
                Button("Show All Recordings") {
                    withAnimation(reduceMotion ? nil : .snappy) {
                        store.selectedEnvironment = nil
                    }
                }
                .buttonStyle(.bordered)
            }
        }
    }

    // MARK: - Delete + Native UndoManager Integration

    private func performDelete(id: UUID) {
        let deletedTitle = store.recording(withID: id)?.title ?? "Recording"
        withAnimation(reduceMotion ? nil : .snappy) {
            store.deleteRecording(id: id)
            if selectedRecordingID == id {
                selectedRecordingID = nil
            }
        }

        AccessibilityNotification.Announcement("Deleted \(deletedTitle)").post()

        undoManager?.registerUndo(withTarget: store) { targetStore in
            Task { @MainActor in
                if targetStore.lastDeletedID == id {
                    let restored = targetStore.undoLastDelete()
                    if restored {
                        AccessibilityNotification.Announcement("Restored \(deletedTitle)").post()
                    }
                }
            }
        }
        undoManager?.setActionName("Delete Recording")
    }

    private func performUndoDelete() {
        let title = store.lastDeletedTitle ?? "Recording"
        withAnimation(reduceMotion ? nil : .snappy) {
            let restored = store.undoLastDelete()
            if restored {
                AccessibilityNotification.Announcement("Restored \(title)").post()
            }
            if !store.canUndoDelete {
                showUndoBanner = false
            }
        }
    }

    private func formattedTotalDuration(for list: [FieldRecording]) -> String {
        let totalMinutes = Int((list.reduce(0) { $0 + $1.duration } / 60).rounded())
        if totalMinutes >= 60 {
            let hours = totalMinutes / 60
            let mins = totalMinutes % 60
            return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
        }
        return "\(totalMinutes)m"
    }
}

// MARK: - Signature Moment 2: iOS 26 Liquid Glass Floating Transport Dock (Isolated Leaf)

private struct LiquidGlassTransportDock: View {
    @Bindable var store: RecordingStore
    @Binding var showUndoBanner: Bool
    let onSelectRecording: (UUID) -> Void
    let onOpenRecorder: () -> Void
    let onUndoDelete: () -> Void

    @Namespace private var dockNamespace
    @State private var skipFeedbackTrigger: Int = 0
    @State private var recordFeedbackTrigger: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        let isCompactHeight = verticalSizeClass == .compact

        GlassEffectContainer(spacing: 10) {
            VStack(spacing: isCompactHeight ? 6 : 8) {
                if showUndoBanner && store.canUndoDelete {
                    undoGlassBanner
                        .glassEffectID("undoBanner", in: dockNamespace)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                }

                HStack(spacing: 10) {
                    if let active = store.activeRecording {
                        activeTransportCapsule(for: active)
                            .glassEffectID("transportCapsule", in: dockNamespace)
                    } else {
                        Spacer()
                    }

                    recordTriggerButton
                        .glassEffectID("recordTrigger", in: dockNamespace)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, isCompactHeight ? 4 : 6)
        .padding(.bottom, isCompactHeight ? 2 : 2)
        .sensoryFeedback(.selection, trigger: skipFeedbackTrigger)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: recordFeedbackTrigger)
    }

    private var undoGlassBanner: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let bannerLayout = isAX
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 12))

        return bannerLayout {
            Text("Deleted “\(store.lastDeletedTitle ?? "Recording")”")
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(isAX ? 2 : 1)
                .fixedSize(horizontal: false, vertical: true)

            if !isAX {
                Spacer(minLength: 8)
            }

            HStack(spacing: 4) {
                Button("Undo") {
                    onUndoDelete()
                }
                .font(.subheadline.weight(.semibold))
                .tint(.accentColor)
                .frame(minWidth: 48, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityHint("Restores the deleted recording with all markers and notes")

                if isAX {
                    Spacer(minLength: 8)
                }

                Button("Dismiss", systemImage: "xmark") {
                    withAnimation(reduceMotion ? nil : .snappy) {
                        showUndoBanner = false
                    }
                }
                .labelStyle(.iconOnly)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityHint("Hides this undo notice")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, isAX ? 8 : 4)
        .glassEffect(.regular, in: isAX ? AnyShape(RoundedRectangle(cornerRadius: 24, style: .continuous)) : AnyShape(Capsule()))
    }

    private func activeTransportCapsule(for active: FieldRecording) -> some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let isRegular = horizontalSizeClass == .regular
        let progress = active.duration > 0
            ? min(1, max(0, store.playbackPosition / active.duration))
            : 0

        return HStack(spacing: 2) {
            Button {
                onSelectRecording(active.id)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(active.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(isAX ? 2 : 1)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 5) {
                        Text(TimecodeFormatter.formatCompact(store.playbackPosition))
                            .contentTransition(.numericText())
                            .foregroundStyle(store.isPlaying ? Color.accentColor : .secondary)

                        Text("/")
                            .foregroundStyle(.tertiary)

                        Text(TimecodeFormatter.formatCompact(active.duration))
                            .foregroundStyle(.secondary)

                        if store.playbackSpeed != .normal && !isAX {
                            Text(store.playbackSpeed.label)
                                .fontWeight(.semibold)
                                .foregroundStyle(.tint)
                                .padding(.leading, 2)
                        }
                    }
                    .font(.caption.monospacedDigit())
                    .fontDesign(.monospaced)
                    .fixedSize(horizontal: !isAX, vertical: true)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.2), value: Int(store.playbackPosition))

                    DockProgressHairline(
                        progress: progress,
                        increasedContrast: contrast == .increased
                    )
                }
                .accessibilityElement(children: .combine)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Active recording: \(active.title)")
            .accessibilityValue("\(TimecodeFormatter.formatAccessible(store.playbackPosition)) of \(TimecodeFormatter.formatAccessible(active.duration))")
            .accessibilityHint("Opens recording details and waveform scrubber")

            HStack(spacing: 0) {
                if isRegular && !isAX {
                    Button("Rewind 15 seconds", systemImage: "gobackward.15") {
                        store.skip(by: -15)
                        skipFeedbackTrigger += 1
                    }
                    .labelStyle(.iconOnly)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
                    .buttonStyle(TactileInstrumentButtonStyle())
                    .accessibilityHint("Rewinds playback by 15 seconds")
                }

                Button {
                    withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                        store.togglePlayback()
                    }
                } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.body.weight(.semibold))
                        .contentTransition(.symbolEffect(.replace))
                        .foregroundStyle(.tint)
                        .frame(width: 48, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(TactileInstrumentButtonStyle())
                .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: store.isPlaying)
                .accessibilityLabel(store.isPlaying ? "Pause" : "Play")
                .accessibilityHint(store.isPlaying ? "Pauses playback" : "Starts playback")

                if !isAX {
                    Button("Forward 15 seconds", systemImage: "goforward.15") {
                        store.skip(by: 15)
                        skipFeedbackTrigger += 1
                    }
                    .labelStyle(.iconOnly)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
                    .buttonStyle(TactileInstrumentButtonStyle())
                    .accessibilityHint("Skips playback forward by 15 seconds")
                }
            }
        }
        .padding(.leading, 18)
        .padding(.trailing, 6)
        .padding(.vertical, 5)
        .glassEffect(.regular, in: Capsule())
    }

    private var recordTriggerButton: some View {
        let foreground = TapeNoteStyle.onAccentForeground(for: colorScheme)

        return Button {
            recordFeedbackTrigger += 1
            onOpenRecorder()
        } label: {
            Image(systemName: "mic.fill")
                .font(.title3.weight(.semibold))
                .foregroundStyle(foreground)
                .frame(width: 58, height: 58)
                .contentShape(Circle())
        }
        .buttonStyle(TactileInstrumentButtonStyle())
        .glassEffect(.regular.tint(.accentColor).interactive(), in: Circle())
        .keyboardShortcut("n", modifiers: .command)
        .accessibilityLabel("New Recording")
        .accessibilityHint("Opens the live field recorder")
    }
}

/// Crisp 2pt milled hairline progress rail inside the Liquid Glass transport capsule.
private struct DockProgressHairline: View {
    let progress: Double
    let increasedContrast: Bool

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0 else { return }
            let clamped = min(1, max(0, progress))
            let trackPath = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: size.height / 2)
            context.fill(
                trackPath,
                with: .color(TapeNoteStyle.instrumentInk.opacity(increasedContrast ? 0.32 : 0.16))
            )
            if clamped > 0 {
                let fillWidth = max(size.height, size.width * CGFloat(clamped))
                let fillPath = Path(
                    roundedRect: CGRect(x: 0, y: 0, width: fillWidth, height: size.height),
                    cornerRadius: size.height / 2
                )
                context.fill(fillPath, with: .color(.accentColor))
            }
        }
        .frame(height: 2.5)
        .accessibilityHidden(true)
    }
}

// MARK: - Quiet, Canonical Recording Row (Granular @Observable Isolation)

private struct RecordingRowView: View {
    let store: RecordingStore
    let recording: FieldRecording
    let isActive: Bool
    let isPlaying: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let headerLayout = isAX
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))

        return VStack(alignment: .leading, spacing: 7) {
            VStack(alignment: .leading, spacing: 2) {
                headerLayout {
                    Text(recording.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(isAX ? nil : 2)
                        .fixedSize(horizontal: false, vertical: true)

                    if !isAX {
                        Spacer(minLength: 8)
                    }

                    Text(TimecodeFormatter.formatCompact(recording.duration))
                        .font(.subheadline.monospacedDigit().weight(.medium))
                        .fontDesign(.monospaced)
                        .foregroundStyle(isActive ? Color.accentColor : .secondary)
                        .fixedSize(horizontal: true, vertical: false)
                        .accessibilityLabel(TimecodeFormatter.formatAccessible(recording.duration))
                }

                Text("\(recording.location) · \(TapeNoteStyle.shortDate(recording.recordedAt))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(isAX ? nil : 1)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if isActive {
                ActiveMiniWaveformSlot(store: store, recording: recording)
            } else {
                MiniWaveformView(
                    samples: recording.waveformSamples,
                    progress: 0,
                    isActive: false,
                    duration: recording.duration,
                    markers: recording.markers
                )
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    environmentLabel(singleLine: true)
                    markerCountLabel(singleLine: true)
                    Spacer(minLength: 4)
                    sampleRateLabel(singleLine: true)
                }

                VStack(alignment: .leading, spacing: 4) {
                    environmentLabel(singleLine: false)
                    FlowLayout(spacing: 12, lineSpacing: 4) {
                        markerCountLabel(singleLine: false)
                        sampleRateLabel(singleLine: false)
                    }
                }
            }
            .font(.footnote)
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
        .accessibilityValue(rowAccessibilityValue)
        .accessibilityHint("Opens recording details")
    }

    private var rowAccessibilityValue: String {
        [
            isPlaying ? "Playing" : nil,
            recording.isPinned ? "Pinned" : nil
        ]
        .compactMap { $0 }
        .joined(separator: ", ")
    }

    private func environmentLabel(singleLine: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: recording.environment.symbolName)
                .accessibilityHidden(true)
            Text(recording.environment.displayName)
        }
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: singleLine, vertical: true)
    }

    @ViewBuilder
    private func markerCountLabel(singleLine: Bool) -> some View {
        if !recording.markers.isEmpty {
            let count = recording.markers.count
            HStack(spacing: 4) {
                Image(systemName: "flag")
                    .foregroundStyle(TapeNoteStyle.markerTint)
                    .accessibilityHidden(true)
                Text("\(count)")
                    .monospacedDigit()
            }
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: singleLine, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(count == 1 ? "1 chapter marker" : "\(count) chapter markers")
        }
    }

    private func sampleRateLabel(singleLine: Bool) -> some View {
        Text("\(recording.sampleRateHz / 1000) kHz")
            .monospacedDigit()
            .fontDesign(.monospaced)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: singleLine, vertical: true)
            .accessibilityLabel("\(recording.sampleRateHz / 1000) kilohertz")
    }
}

/// Tiny leaf view isolating 20Hz `playbackPosition` subscriptions exclusively to the active row.
private struct ActiveMiniWaveformSlot: View {
    let store: RecordingStore
    let recording: FieldRecording

    var body: some View {
        let progress = recording.duration > 0
            ? min(1, max(0, store.playbackPosition / recording.duration))
            : 0
        MiniWaveformView(
            samples: recording.waveformSamples,
            progress: progress,
            isActive: true,
            duration: recording.duration,
            markers: recording.markers
        )
    }
}
