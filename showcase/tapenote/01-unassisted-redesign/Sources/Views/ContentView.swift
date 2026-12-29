import SwiftUI

struct ContentView: View {
    @Bindable var store: RecordingStore

    @State private var showRecordingSheet: Bool = false
    @State private var editingRecording: FieldRecording? = nil
    @State private var showUndoToast: Bool = false
    @State private var navigationPath = NavigationPath()
    @State private var hapticSelectionTrigger: Int = 0
    @State private var hapticImpactTrigger: Int = 0

    private var pinnedRecordings: [FieldRecording] {
        store.filteredRecordings.filter(\.isPinned)
    }

    private var unpinnedRecordings: [FieldRecording] {
        store.filteredRecordings.filter { !$0.isPinned }
    }

    private var showGroupedSections: Bool {
        !pinnedRecordings.isEmpty && !unpinnedRecordings.isEmpty
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            List {
                // Quiet environment filter bar
                Section {
                    environmentFilterStrip
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                if store.filteredRecordings.isEmpty {
                    Section {
                        emptyStateView
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                } else if showGroupedSections {
                    Section {
                        ForEach(pinnedRecordings) { recording in
                            recordingRow(for: recording)
                        }
                    } header: {
                        sectionHeader("Pinned", count: pinnedRecordings.count)
                    }

                    Section {
                        ForEach(unpinnedRecordings) { recording in
                            recordingRow(for: recording)
                        }
                    } header: {
                        sectionHeader("Library", count: unpinnedRecordings.count)
                    } footer: {
                        libraryFooter
                    }
                } else {
                    Section {
                        ForEach(store.filteredRecordings) { recording in
                            recordingRow(for: recording)
                        }
                    } header: {
                        if let env = store.selectedEnvironment {
                            sectionHeader(env.displayName, count: store.filteredRecordings.count)
                        } else if !pinnedRecordings.isEmpty && unpinnedRecordings.isEmpty {
                            sectionHeader("Pinned", count: pinnedRecordings.count)
                        }
                    } footer: {
                        libraryFooter
                    }
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(.compact)
            .scrollContentBackground(.hidden)
            .background(TapeNoteTheme.canvas.ignoresSafeArea())
            .navigationTitle("TapeNote")
            .navigationBarTitleDisplayMode(.large)
            .searchable(
                text: $store.searchQuery,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search tapes, places, notes, tags"
            )
            .toolbar {
                if store.canUndoDelete {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Undo Delete", systemImage: "arrow.uturn.backward") {
                            withAnimation(.snappy(duration: 0.3)) {
                                store.undoLastDelete()
                                showUndoToast = false
                            }
                            hapticImpactTrigger += 1
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomLiquidGlassDock
            }
            .navigationDestination(for: UUID.self) { recordingID in
                RecordingDetailView(store: store, recordingID: recordingID)
            }
            .sheet(isPresented: $showRecordingSheet) {
                RecordingSheetView(store: store)
            }
            .sheet(item: $editingRecording) { recording in
                TrimAndEditSheetView(store: store, recording: recording)
            }
            .onChange(of: store.canUndoDelete) { _, canUndo in
                withAnimation(.snappy(duration: 0.28)) {
                    showUndoToast = canUndo
                }
            }
            .task(id: store.isPlaying) {
                guard store.isPlaying else { return }
                while !Task.isCancelled && store.isPlaying {
                    try? await Task.sleep(for: .milliseconds(100))
                    guard !Task.isCancelled && store.isPlaying else { break }
                    store.advancePlayback(by: 0.1)
                }
            }
            .sensoryFeedback(.selection, trigger: hapticSelectionTrigger)
            .sensoryFeedback(.impact(weight: .light), trigger: hapticImpactTrigger)
        }
    }

    // MARK: - Section Headers & Footer

    private func sectionHeader(_ title: String, count: Int) -> some View {
        HStack(spacing: 6) {
            Text(title)
            Text("\(count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.tertiary)
        }
    }

    private var libraryFooter: some View {
        HStack {
            Spacer()
            Text("\(store.recordings.count) recordings · \(TapeNoteTheme.formatLibraryDuration(store.totalDuration)) · \(store.totalMarkerCount) markers")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.tertiary)
            Spacer()
        }
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    // MARK: - Environment Filter Strip

    private var environmentFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterPill(
                    title: "All",
                    symbol: nil,
                    isSelected: store.selectedEnvironment == nil,
                    tint: .primary
                ) {
                    withAnimation(.snappy(duration: 0.22)) {
                        store.selectedEnvironment = nil
                    }
                    hapticSelectionTrigger += 1
                }

                ForEach(AcousticEnvironment.allCases) { env in
                    filterPill(
                        title: env.displayName,
                        symbol: env.symbolName,
                        isSelected: store.selectedEnvironment == env,
                        tint: env.inkColor
                    ) {
                        withAnimation(.snappy(duration: 0.22)) {
                            store.selectedEnvironment = (store.selectedEnvironment == env) ? nil : env
                        }
                        hapticSelectionTrigger += 1
                    }
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
    }

    private func filterPill(
        title: String,
        symbol: String?,
        isSelected: Bool,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.caption.weight(.medium))
                }
                Text(title)
                    .font(.subheadline.weight(isSelected ? .semibold : .medium))
            }
            .foregroundStyle(isSelected ? Color(.systemBackground) : .primary)
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .background {
                if isSelected {
                    Capsule().fill(tint == .primary ? Color.primary : tint)
                } else {
                    Capsule()
                        .fill(TapeNoteTheme.surface)
                        .overlay(
                            Capsule().stroke(TapeNoteTheme.hairline.opacity(0.35), lineWidth: 0.5)
                        )
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Recording Row

    private func recordingRow(for recording: FieldRecording) -> some View {
        let isActive = store.activeRecordingID == recording.id
        let isPlaying = isActive && store.isPlaying
        let progress = isActive && recording.duration > 0
            ? min(1, max(0, store.playbackPosition / recording.duration))
            : 0

        return RecordingRowView(
            recording: recording,
            isActive: isActive,
            isPlaying: isPlaying,
            showPinIndicator: recording.isPinned && !showGroupedSections,
            progress: progress,
            onPlayPause: {
                if isActive {
                    store.togglePlayback()
                } else {
                    store.selectRecording(recording.id)
                    store.isPlaying = true
                }
                hapticImpactTrigger += 1
            }
        )
        .contentShape(Rectangle())
        .onTapGesture {
            store.selectRecording(recording.id)
            navigationPath.append(recording.id)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                withAnimation(.snappy(duration: 0.25)) {
                    store.togglePin(for: recording.id)
                }
                hapticSelectionTrigger += 1
            } label: {
                Label(
                    recording.isPinned ? "Unpin" : "Pin",
                    systemImage: recording.isPinned ? "pin.slash.fill" : "pin.fill"
                )
            }
            .tint(TapeNoteTheme.amber)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                withAnimation(.snappy(duration: 0.28)) {
                    store.deleteRecording(id: recording.id)
                    showUndoToast = true
                }
                hapticImpactTrigger += 1
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .contextMenu {
            Button {
                if isActive {
                    store.togglePlayback()
                } else {
                    store.selectRecording(recording.id)
                    store.isPlaying = true
                }
            } label: {
                Label(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill")
            }

            Button {
                withAnimation(.snappy(duration: 0.25)) {
                    store.togglePin(for: recording.id)
                }
            } label: {
                Label(
                    recording.isPinned ? "Unpin Recording" : "Pin Recording",
                    systemImage: recording.isPinned ? "pin.slash" : "pin"
                )
            }

            Button {
                editingRecording = recording
            } label: {
                Label("Trim & Edit", systemImage: "scissors")
            }

            Divider()

            Button(role: .destructive) {
                withAnimation(.snappy(duration: 0.28)) {
                    store.deleteRecording(id: recording.id)
                    showUndoToast = true
                }
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        ContentUnavailableView {
            Label("No Matching Tapes", systemImage: "waveform.badge.magnifyingglass")
        } description: {
            Text("Try a different acoustic environment or clear your search query.")
        } actions: {
            Button("Reset Filters") {
                withAnimation(.snappy(duration: 0.22)) {
                    store.selectedEnvironment = nil
                    store.searchQuery = ""
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.vertical, 32)
    }

    // MARK: - Bottom Liquid Glass Dock

    private var bottomLiquidGlassDock: some View {
        GlassEffectContainer(spacing: 12) {
            VStack(spacing: 10) {
                if showUndoToast && store.canUndoDelete {
                    undoGlassPill
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                HStack(spacing: 12) {
                    if let active = store.activeRecording {
                        miniPlayerGlassBar(for: active)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        Spacer()
                    }

                    recordTriggerButton
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 8)
        }
    }

    private var undoGlassPill: some View {
        HStack(spacing: 10) {
            Image(systemName: "trash")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text("Deleted \"\(store.lastDeletedTitle ?? "Recording")\"")
                .font(.footnote.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 4)

            Button("Undo") {
                withAnimation(.snappy(duration: 0.28)) {
                    store.undoLastDelete()
                    showUndoToast = false
                }
                hapticImpactTrigger += 1
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(TapeNoteTheme.vermilion)

            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    showUndoToast = false
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
            }
            .accessibilityLabel("Dismiss undo banner")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private func miniPlayerGlassBar(for active: FieldRecording) -> some View {
        let progress = active.duration > 0 ? min(1, max(0, store.playbackPosition / active.duration)) : 0

        return HStack(spacing: 8) {
            // Tap title/meta to open full deck
            Button {
                navigationPath.append(active.id)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: active.environment.symbolName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(active.environment.inkColor)
                        .frame(width: 26, height: 26)
                        .background(active.environment.inkColor.opacity(0.14), in: Circle())

                    VStack(alignment: .leading, spacing: 1) {
                        Text(active.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        HStack(spacing: 4) {
                            Text("\(TimecodeFormatter.formatCompact(store.playbackPosition)) / \(TimecodeFormatter.formatCompact(active.duration))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                            if store.playbackSpeed != .normal {
                                Text("· \(store.playbackSpeed.label)")
                                    .font(.caption2.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(TapeNoteTheme.vermilion)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 0) {
                Button {
                    store.skip(by: -15)
                    hapticSelectionTrigger += 1
                } label: {
                    Image(systemName: "gobackward.15")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(width: 30, height: 34)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Skip back 15 seconds")

                Button {
                    store.togglePlayback()
                    hapticImpactTrigger += 1
                } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(TapeNoteTheme.vermilion)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(store.isPlaying ? "Pause playback" : "Play recording")

                Button {
                    store.skip(by: 15)
                    hapticSelectionTrigger += 1
                } label: {
                    Image(systemName: "goforward.15")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.primary)
                        .frame(width: 30, height: 34)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Skip forward 15 seconds")
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 8)
        .padding(.vertical, 9)
        .overlay(alignment: .bottom) {
            if progress > 0 {
                GeometryReader { proxy in
                    Rectangle()
                        .fill(TapeNoteTheme.vermilion.opacity(0.85))
                        .frame(width: max(0, (proxy.size.width - 40) * CGFloat(progress)), height: 2)
                        .padding(.horizontal, 20)
                }
                .frame(height: 2)
                .allowsHitTesting(false)
            }
        }
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    /// Sculptural hardware-inspired record trigger inside Liquid Glass.
    private var recordTriggerButton: some View {
        Button {
            hapticImpactTrigger += 1
            showRecordingSheet = true
        } label: {
            ZStack {
                Circle()
                    .stroke(TapeNoteTheme.vermilion.opacity(0.28), lineWidth: 2)
                    .frame(width: 40, height: 40)

                Circle()
                    .fill(TapeNoteTheme.vermilion)
                    .frame(width: 30, height: 30)

                Image(systemName: "mic.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 54, height: 54)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
        .accessibilityLabel("Record new field tape")
    }
}

// MARK: - Editorial Recording Row

private struct RecordingRowView: View {
    let recording: FieldRecording
    let isActive: Bool
    let isPlaying: Bool
    let showPinIndicator: Bool
    let progress: Double
    let onPlayPause: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Top editorial header
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        if showPinIndicator {
                            Image(systemName: "pin.fill")
                                .font(.caption2)
                                .foregroundStyle(TapeNoteTheme.amber)
                                .accessibilityLabel("Pinned")
                        }

                        Text(recording.title)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(isActive ? TapeNoteTheme.vermilion : .primary)
                            .lineLimit(2)
                    }

                    Text("\(recording.location) · \(recording.recordedAt.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                HStack(spacing: 6) {
                    Text(TimecodeFormatter.formatCompact(recording.duration))
                        .font(.subheadline.monospacedDigit().weight(.medium))
                        .foregroundStyle(isActive ? TapeNoteTheme.vermilion : .secondary)

                    Button(action: onPlayPause) {
                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(isActive ? TapeNoteTheme.vermilion : .secondary)
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isPlaying ? "Pause \(recording.title)" : "Play \(recording.title)")
                }
            }

            // Crisp Canvas waveform preview
            MiniWaveformView(
                samples: recording.waveformSamples,
                progress: progress,
                isActive: isActive,
                accentColor: recording.environment.inkColor,
                markers: recording.markers,
                duration: recording.duration
            )

            // Quiet technical metadata strip (HStack avoids List's Label icon column indent)
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Image(systemName: recording.environment.symbolName)
                        .font(.caption2.weight(.medium))
                    Text(recording.environment.displayName)
                        .font(.caption2.weight(.medium))
                }
                .foregroundStyle(recording.environment.inkColor)

                Text(TapeNoteTheme.formatSampleRate(recording.sampleRateHz))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)

                if !recording.tags.isEmpty {
                    Text(recording.tags.prefix(3).map { "#\($0)" }.joined(separator: "  "))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if !recording.markers.isEmpty {
                    HStack(spacing: 3) {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(TapeNoteTheme.amber)
                        Text("\(recording.markers.count)")
                            .font(.caption2.monospacedDigit().weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("\(recording.markers.count) chapter markers")
                }
            }
        }
        .padding(.vertical, 6)
    }
}
