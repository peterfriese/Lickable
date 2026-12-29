import SwiftUI

struct RecordingDetailView: View {
    @Bindable var store: RecordingStore
    let recordingID: UUID

    @State private var newMarkerTitle: String = ""
    @State private var showTrimSheet: Bool = false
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

    var body: some View {
        Group {
            if let rec = recording {
                ScrollView {
                    VStack(spacing: 18) {
                        headerBanner(for: rec)
                        waveformAndControlsCard(for: rec)
                        chapterMarkersSection(for: rec)
                        notesAndTagsSection(for: rec)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 36)
                }
                .background(TapeNotePalette.canvasBackground.ignoresSafeArea())
                .navigationTitle("Field Tape")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            store.togglePin(for: rec.id)
                        } label: {
                            Image(systemName: rec.isPinned ? "star.fill" : "star")
                                .foregroundStyle(rec.isPinned ? .yellow : .primary)
                        }

                        Button {
                            showTrimSheet = true
                        } label: {
                            Label("Trim & Edit", systemImage: "scissors")
                        }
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
            } else {
                ContentUnavailableView(
                    "Recording Removed",
                    systemImage: "waveform.slash",
                    description: Text("This field recording is no longer in your library.")
                )
            }
        }
    }

    private func headerBanner(for rec: FieldRecording) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Label(rec.environment.displayName, systemImage: rec.environment.symbolName)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.22), in: Capsule())

                Spacer()

                Text("\(rec.sampleRateHz / 1000) kHz • PCM")
                    .font(.caption2.monospacedDigit().weight(.bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.black.opacity(0.22), in: Capsule())
            }

            Text(rec.title)
                .font(.title2.weight(.heavy))
                .foregroundStyle(.white)

            HStack(spacing: 14) {
                Label(rec.location, systemImage: "mappin.and.ellipse")
                Label(rec.recordedAt.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(.white.opacity(0.9))

            Button {
                showTrimSheet = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                    Text("Trim & Edit Recording")
                        .fontWeight(.bold)
                }
                .font(.subheadline)
                .foregroundStyle(rec.environment.primaryColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.white, in: Capsule())
            }
            .padding(.top, 2)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(rec.environment.badgeGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: rec.environment.primaryColor.opacity(0.28), radius: 12, y: 5)
    }

    private func waveformAndControlsCard(for rec: FieldRecording) -> some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("CURRENT TIMECODE")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(TimecodeFormatter.formatPrecise(displayedPosition))
                        .font(.system(size: 30, weight: .heavy, design: .monospaced))
                        .foregroundStyle(rec.environment.primaryColor)
                        .contentTransition(.numericText())
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("TOTAL LENGTH")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text(TimecodeFormatter.formatPrecise(rec.duration))
                        .font(.headline.monospacedDigit().weight(.bold))
                        .foregroundStyle(.primary)
                }
            }

            InteractiveWaveformView(
                samples: rec.waveformSamples,
                duration: rec.duration,
                currentTime: displayedPosition,
                markers: rec.markers,
                accentGradient: rec.environment.badgeGradient,
                accentColor: rec.environment.primaryColor
            ) { targetTime in
                store.selectRecording(rec.id)
                store.seek(to: targetTime)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(rec.environment.primaryColor.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            // Playback controls
            HStack(spacing: 16) {
                Button {
                    store.cyclePlaybackSpeed()
                } label: {
                    Text(store.playbackSpeed.label)
                        .font(.subheadline.monospacedDigit().weight(.bold))
                        .foregroundStyle(rec.environment.primaryColor)
                        .frame(width: 56, height: 42)
                        .background(rec.environment.primaryColor.opacity(0.12), in: Capsule())
                }

                Spacer()

                Button {
                    store.selectRecording(rec.id)
                    store.skip(by: -15)
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: "gobackward.15")
                            .font(.title2.weight(.semibold))
                        Text("-15s")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(.primary)
                    .frame(width: 50, height: 50)
                }

                Button {
                    store.selectRecording(rec.id)
                    store.togglePlayback()
                } label: {
                    Image(systemName: (isActive && store.isPlaying) ? "pause.fill" : "play.fill")
                        .font(.title.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                        .background(rec.environment.badgeGradient, in: Circle())
                        .shadow(color: rec.environment.primaryColor.opacity(0.45), radius: 10, y: 4)
                }

                Button {
                    store.selectRecording(rec.id)
                    store.skip(by: 15)
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: "goforward.15")
                            .font(.title2.weight(.semibold))
                        Text("+15s")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(.primary)
                    .frame(width: 50, height: 50)
                }

                Spacer()

                Button {
                    store.selectRecording(rec.id)
                    store.addMarker(title: "", at: displayedPosition, to: rec.id)
                } label: {
                    Image(systemName: "flag.badge.plus.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                        .frame(width: 44, height: 42)
                        .background(Color.orange.opacity(0.14), in: Capsule())
                }
                .accessibilityLabel("Quick drop chapter marker")
            }
        }
        .padding(18)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(rec.environment.primaryColor.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
    }

    private func chapterMarkersSection(for rec: FieldRecording) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Chapter Markers (\(rec.markers.count))", systemImage: "bookmark.fill")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.primary)
                Spacer()
                Text("At \(TimecodeFormatter.formatCompact(displayedPosition))")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.orange)
            }

            HStack(spacing: 8) {
                TextField("Label for new marker...", text: $newMarkerTitle)
                    .focused($isMarkerFieldFocused)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                Button {
                    store.selectRecording(rec.id)
                    store.addMarker(title: newMarkerTitle, at: displayedPosition, to: rec.id)
                    newMarkerTitle = ""
                    isMarkerFieldFocused = false
                } label: {
                    Label("Drop", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                }
            }

            if rec.markers.isEmpty {
                Text("No chapter markers yet. Scrub the waveform and drop a marker to bookmark key acoustic moments.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 8) {
                    ForEach(rec.markers) { marker in
                        HStack(spacing: 12) {
                            Button {
                                store.selectRecording(rec.id)
                                store.seek(to: marker.timestamp)
                            } label: {
                                HStack(spacing: 10) {
                                    Text(TimecodeFormatter.formatCompact(marker.timestamp))
                                        .font(.caption.monospacedDigit().weight(.bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 5)
                                        .background(rec.environment.badgeGradient, in: Capsule())

                                    Text(marker.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)

                                    Spacer()
                                }
                            }
                            .buttonStyle(.plain)

                            Button(role: .destructive) {
                                store.removeMarker(markerID: marker.id, from: rec.id)
                            } label: {
                                Image(systemName: "trash.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(.red.opacity(0.8))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Delete marker \(marker.title)")
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(rec.environment.primaryColor.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }
        }
        .padding(18)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.orange.opacity(0.2), lineWidth: 1)
        )
    }

    private func notesAndTagsSection(for rec: FieldRecording) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Acoustic Journal Notes", systemImage: "note.text")
                    .font(.headline.weight(.bold))
                Spacer()
                Button("Edit") {
                    showTrimSheet = true
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(rec.environment.primaryColor)
            }

            if rec.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("No notes added yet. Tap Edit to record mic placement, weather, or AI transcription thoughts.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text(rec.notes)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(.secondarySystemBackground).opacity(0.7), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if !rec.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(rec.tags, id: \.self) { tag in
                            let chipColor = TapeNotePalette.tagColor(for: tag)
                            Text("#\(tag)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(chipColor, in: Capsule())
                        }
                    }
                }
            }

            Button(role: .destructive) {
                store.deleteRecording(id: rec.id)
                dismiss()
            } label: {
                Label("Delete Recording", systemImage: "trash")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .padding(.top, 4)
        }
        .padding(18)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.indigo.opacity(0.14), lineWidth: 1)
        )
    }
}
