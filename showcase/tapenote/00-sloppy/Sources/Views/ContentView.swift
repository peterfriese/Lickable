import SwiftUI

struct ContentView: View {
    @Bindable var store: RecordingStore

    @State private var showProTip: Bool = true
    @State private var showRecordingSheet: Bool = false
    @State private var showUndoToast: Bool = false
    @State private var navigationPath = NavigationPath()

    private var totalHoursFormatted: String {
        let hours = store.totalDuration / 3600.0
        return String(format: "%.1f hrs", hours)
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack(alignment: .bottom) {
                TapeNotePalette.canvasBackground
                    .ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 16) {
                        heroBanner

                        if showProTip {
                            proTipCard
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        searchAndFilterSection

                        if store.filteredRecordings.isEmpty {
                            emptyResultsCard
                        } else {
                            ForEach(store.filteredRecordings) { recording in
                                RecordingCardView(
                                    recording: recording,
                                    isActive: store.activeRecordingID == recording.id,
                                    isPlaying: store.activeRecordingID == recording.id && store.isPlaying,
                                    progress: store.activeRecordingID == recording.id && recording.duration > 0
                                        ? store.playbackPosition / recording.duration
                                        : 0,
                                    onOpen: {
                                        store.selectRecording(recording.id)
                                        navigationPath.append(recording.id)
                                    },
                                    onTogglePin: {
                                        withAnimation(.spring(duration: 0.25)) {
                                            store.togglePin(for: recording.id)
                                        }
                                    },
                                    onDelete: {
                                        withAnimation(.spring(duration: 0.3)) {
                                            store.deleteRecording(id: recording.id)
                                            showUndoToast = true
                                        }
                                    },
                                    onWaveformTap: {
                                        store.selectRecording(recording.id)
                                        navigationPath.append(recording.id)
                                    }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, store.activeRecording != nil ? 176 : 112)
                }

                bottomFloatingOverlays
            }
            .navigationBarHidden(true)
            .navigationDestination(for: UUID.self) { recordingID in
                RecordingDetailView(store: store, recordingID: recordingID)
            }
            .sheet(isPresented: $showRecordingSheet) {
                RecordingSheetView(store: store)
            }
            .onChange(of: store.canUndoDelete) { _, canUndo in
                if canUndo {
                    withAnimation(.spring(duration: 0.3)) {
                        showUndoToast = true
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.2)) {
                        showUndoToast = false
                    }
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
        }
    }

    // MARK: - Hero Banner

    private var heroBanner: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Image(systemName: "waveform.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                        Text("TapeNote")
                            .font(.title.weight(.black))
                            .foregroundStyle(.white)
                    }
                    Text("AI Field Recorder & Acoustic Journal")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.86))
                }

                Spacer()

                HStack(spacing: 5) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 7, height: 7)
                    Text("Offline Mode • Local Storage")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.white.opacity(0.18), in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.28), lineWidth: 1))
            }

            HStack(spacing: 10) {
                heroMetricTile(
                    icon: "mic.fill",
                    value: "\(store.recordings.count)",
                    label: "Recordings"
                )
                heroMetricTile(
                    icon: "clock.fill",
                    value: totalHoursFormatted,
                    label: "Hours Recorded"
                )
                heroMetricTile(
                    icon: "bookmark.fill",
                    value: "\(store.totalMarkerCount)",
                    label: "Markers"
                )
            }
        }
        .padding(18)
        .background(
            ZStack {
                TapeNotePalette.heroGradient
                Circle()
                    .fill(Color.cyan.opacity(0.25))
                    .frame(width: 140, height: 140)
                    .blur(radius: 26)
                    .offset(x: 120, y: -55)
                Circle()
                    .fill(Color.pink.opacity(0.32))
                    .frame(width: 120, height: 120)
                    .blur(radius: 24)
                    .offset(x: -110, y: 65)
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        )
        .shadow(color: Color.indigo.opacity(0.34), radius: 16, y: 8)
    }

    private func heroMetricTile(icon: String, value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.yellow)
                Text(value)
                    .font(.headline.monospacedDigit().weight(.heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.82))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 11)
        .padding(.vertical, 10)
        .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(.white.opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Inline Pro Tip Card

    private var proTipCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(
                    LinearGradient(colors: [.orange, .pink], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: Circle()
                )

            Text("Pro Tip: Tap any waveform to scrub or drop chapter markers!")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 4)

            Button("Got it") {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showProTip = false
                }
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(TapeNotePalette.primaryActionGradient, in: Capsule())
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: [Color.orange.opacity(0.14), Color.pink.opacity(0.10), Color.white],
                startPoint: .leading,
                endPoint: .trailing
            ),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.pink.opacity(0.24), lineWidth: 1)
        )
    }

    // MARK: - Search & Filter Pills

    private var searchAndFilterSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.indigo)
                    .fontWeight(.semibold)

                TextField("Search tapes, locations, notes, or tags...", text: $store.searchQuery)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                if !store.searchQuery.isEmpty {
                    Button {
                        store.searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.indigo.opacity(0.18), lineWidth: 1)
            )
            .shadow(color: .indigo.opacity(0.06), radius: 6, y: 2)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    filterPill(
                        title: "All",
                        symbol: "sparkles",
                        isSelected: store.selectedEnvironment == nil,
                        gradient: TapeNotePalette.primaryActionGradient,
                        accent: .indigo
                    ) {
                        withAnimation(.spring(duration: 0.25)) {
                            store.selectedEnvironment = nil
                        }
                    }

                    ForEach(AcousticEnvironment.allCases) { env in
                        filterPill(
                            title: env.displayName,
                            symbol: env.symbolName,
                            isSelected: store.selectedEnvironment == env,
                            gradient: env.badgeGradient,
                            accent: env.primaryColor
                        ) {
                            withAnimation(.spring(duration: 0.25)) {
                                store.selectedEnvironment = env
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func filterPill(
        title: String,
        symbol: String,
        isSelected: Bool,
        gradient: LinearGradient,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.caption.weight(.bold))
                Text(title)
                    .font(.subheadline.weight(.bold))
            }
            .foregroundStyle(isSelected ? .white : accent)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                isSelected
                    ? AnyShapeStyle(gradient)
                    : AnyShapeStyle(Color.white),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.clear : accent.opacity(0.28), lineWidth: 1.2)
            )
            .shadow(color: isSelected ? accent.opacity(0.32) : .clear, radius: 6, y: 3)
        }
        .buttonStyle(.plain)
    }

    private var emptyResultsCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "waveform.badge.magnifyingglass")
                .font(.largeTitle)
                .foregroundStyle(.indigo)
            Text("No matching recordings")
                .font(.headline.weight(.bold))
            Text("Try switching environment filters or clearing your search query.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Reset Filters") {
                store.selectedEnvironment = nil
                store.searchQuery = ""
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(TapeNotePalette.primaryActionGradient, in: Capsule())
            .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Bottom Overlays (Undo Toast + FAB + Mini Player)

    private var bottomFloatingOverlays: some View {
        VStack(spacing: 10) {
            if showUndoToast && store.canUndoDelete {
                undoToastBanner
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            HStack {
                Spacer()
                floatingRecordButton
            }
            .padding(.horizontal, 18)

            if let active = store.activeRecording {
                miniPlayerBar(for: active)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.bottom, 10)
    }

    private var undoToastBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "trash.fill")
                .foregroundStyle(.pink)
            Text("Deleted \"\(store.lastDeletedTitle ?? "Recording")\"")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer()
            Button("Undo") {
                withAnimation(.spring(duration: 0.3)) {
                    store.undoLastDelete()
                    showUndoToast = false
                }
            }
            .font(.subheadline.weight(.heavy))
            .foregroundStyle(.yellow)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.white.opacity(0.14), in: Capsule())

            Button {
                withAnimation {
                    showUndoToast = false
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color(red: 0.14, green: 0.11, blue: 0.24), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.28), radius: 12, y: 6)
        .padding(.horizontal, 16)
    }

    private var floatingRecordButton: some View {
        Button {
            showRecordingSheet = true
        } label: {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.32))
                    .frame(width: 72, height: 72)
                    .blur(radius: 6)

                Circle()
                    .fill(TapeNotePalette.recordButtonGradient)
                    .frame(width: 62, height: 62)
                    .overlay(
                        Circle()
                            .stroke(.white.opacity(0.65), lineWidth: 2.5)
                    )
                    .shadow(color: Color.red.opacity(0.62), radius: 14, y: 6)

                Image(systemName: "mic.fill")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
            }
        }
        .accessibilityLabel("Record new field tape")
    }

    private func miniPlayerBar(for active: FieldRecording) -> some View {
        let progress = active.duration > 0 ? min(1, max(0, store.playbackPosition / active.duration)) : 0
        return VStack(spacing: 0) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.white.opacity(0.16))
                    Rectangle()
                        .fill(active.environment.badgeGradient)
                        .frame(width: proxy.size.width * CGFloat(progress))
                }
            }
            .frame(height: 3.5)

            HStack(spacing: 12) {
                Button {
                    navigationPath.append(active.id)
                } label: {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(active.environment.badgeGradient)
                                .frame(width: 38, height: 38)
                            Image(systemName: active.environment.symbolName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(active.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            HStack(spacing: 6) {
                                Text("\(TimecodeFormatter.formatCompact(store.playbackPosition)) / \(TimecodeFormatter.formatCompact(active.duration))")
                                    .font(.caption2.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.8))
                                Text("• \(store.playbackSpeed.label)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.yellow)
                            }
                        }
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    store.skip(by: -15)
                } label: {
                    Image(systemName: "gobackward.15")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.88))
                        .frame(width: 32, height: 32)
                }

                Button {
                    store.togglePlayback()
                } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(active.environment.badgeGradient, in: Circle())
                }
                .accessibilityLabel(store.isPlaying ? "Pause playback" : "Play recording")

                Button {
                    store.skip(by: 15)
                } label: {
                    Image(systemName: "goforward.15")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white.opacity(0.88))
                        .frame(width: 32, height: 32)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.16, green: 0.12, blue: 0.34),
                    Color(red: 0.25, green: 0.11, blue: 0.38)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: Color.indigo.opacity(0.35), radius: 14, y: 6)
        .padding(.horizontal, 14)
    }
}

// MARK: - Gradient-Tinted Recording Card

private struct RecordingCardView: View {
    let recording: FieldRecording
    let isActive: Bool
    let isPlaying: Bool
    let progress: Double
    let onOpen: () -> Void
    let onTogglePin: () -> Void
    let onDelete: () -> Void
    let onWaveformTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Label(recording.environment.displayName, systemImage: recording.environment.symbolName)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(recording.environment.badgeGradient, in: Capsule())

                        Text(TimecodeFormatter.formatCompact(recording.duration))
                            .font(.caption2.monospacedDigit().weight(.bold))
                            .foregroundStyle(recording.environment.primaryColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(recording.environment.primaryColor.opacity(0.14), in: Capsule())

                        if isActive {
                            Text(isPlaying ? "PLAYING" : "ACTIVE")
                                .font(.caption2.weight(.black))
                                .foregroundStyle(.pink)
                        }
                    }

                    Text(recording.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 10) {
                        Label(recording.location, systemImage: "mappin.and.ellipse")
                        Label(recording.recordedAt.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }

                Spacer(minLength: 4)

                HStack(spacing: 6) {
                    Button(action: onTogglePin) {
                        Image(systemName: recording.isPinned ? "star.fill" : "star")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(recording.isPinned ? .yellow : .secondary)
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.85), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(recording.isPinned ? "Unfavorite recording" : "Favorite recording")

                    Button(action: onDelete) {
                        Image(systemName: "trash.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.red.opacity(0.85))
                            .frame(width: 34, height: 34)
                            .background(Color.white.opacity(0.85), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Delete recording")
                }
            }

            // Mini waveform preview
            MiniWaveformView(
                samples: recording.waveformSamples,
                progress: progress,
                accentGradient: recording.environment.badgeGradient
            )
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .onTapGesture(perform: onWaveformTap)

            // Colorful tag chips + markers badge
            HStack(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(recording.tags, id: \.self) { tag in
                            Text("#\(tag)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(TapeNotePalette.tagColor(for: tag), in: Capsule())
                        }
                    }
                }

                if !recording.markers.isEmpty {
                    Label("\(recording.markers.count)", systemImage: "bookmark.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.14), in: Capsule())
                }
            }
        }
        .padding(16)
        .background(recording.environment.cardTintGradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(
                    isActive ? recording.environment.primaryColor.opacity(0.75) : recording.environment.primaryColor.opacity(0.22),
                    lineWidth: isActive ? 2 : 1
                )
        )
        .shadow(color: recording.environment.primaryColor.opacity(0.12), radius: 10, y: 4)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .onTapGesture(perform: onOpen)
    }
}
