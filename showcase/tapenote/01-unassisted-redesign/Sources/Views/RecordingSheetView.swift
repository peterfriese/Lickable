import SwiftUI

struct RecordingSheetView: View {
    @Bindable var store: RecordingStore
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var location: String = ""
    @State private var environment: AcousticEnvironment = .urban
    @State private var notes: String = ""
    @State private var isRecording: Bool = true
    @State private var elapsedSeconds: TimeInterval = 0
    @State private var meterLevels: [Double] = Array(repeating: 0.10, count: 24)
    @State private var capturedSamples: [Double] = []
    @State private var tickCount: Int = 0
    @State private var pulsePhase: Bool = false
    @State private var hapticImpactTrigger: Int = 0
    @State private var hapticSelectionTrigger: Int = 0

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case title
        case location
        case notes
    }

    private var peakDecibels: Int {
        guard isRecording else { return -48 }
        let peak = meterLevels.max() ?? 0.08
        return Int((-48.0 + peak * 47.0).rounded())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    recorderInstrumentDeck
                    metadataFormSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(TapeNoteTheme.canvas.ignoresSafeArea())
            .navigationTitle("Field Capture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                    .fontWeight(.semibold)
                }
            }
            .safeAreaInset(edge: .bottom) {
                bottomSaveBar
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                pulsePhase = true
            }
        }
        .task(id: isRecording) {
            guard isRecording else { return }
            while !Task.isCancelled && isRecording {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled && isRecording else { break }
                elapsedSeconds += 0.1
                tickCount += 1
                updateSimulatedMeters()
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: hapticImpactTrigger)
        .sensoryFeedback(.selection, trigger: hapticSelectionTrigger)
    }

    // MARK: - Recorder Instrument Deck

    private var recorderInstrumentDeck: some View {
        VStack(spacing: 18) {
            // Status & Peak Readout Header
            HStack {
                HStack(spacing: 7) {
                    Circle()
                        .fill(isRecording ? TapeNoteTheme.vermilion : TapeNoteTheme.amber)
                        .frame(width: 8, height: 8)
                        .opacity(isRecording ? (pulsePhase ? 1.0 : 0.35) : 1.0)

                    Text(isRecording ? "REC · 48 kHz STEREO" : "PAUSED")
                        .font(.caption2.weight(.semibold))
                        .tracking(0.9)
                        .foregroundStyle(isRecording ? TapeNoteTheme.vermilion : .secondary)
                }

                Spacer()

                Text("\(peakDecibels) dBFS")
                    .font(.caption.monospacedDigit().weight(.medium))
                    .foregroundStyle(peakDecibels >= -3 ? TapeNoteTheme.vermilion : .secondary)
            }

            // Large Precision Timecode (crisp snap without 10Hz transition blur)
            Text(TimecodeFormatter.formatPrecise(elapsedSeconds))
                .font(.system(size: 52, weight: .light, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.primary)

            // Dark Anodized Live Tape & Calibrated Level Meter
            LiveMeterCanvasView(
                meterLevels: meterLevels,
                capturedSamples: capturedSamples,
                isRecording: isRecording
            )

            // Tactile Hardware Transport Row
            HStack(spacing: 28) {
                // Reset
                Button {
                    withAnimation(.snappy(duration: 0.22)) {
                        elapsedSeconds = 0
                        capturedSamples.removeAll()
                        meterLevels = Array(repeating: 0.08, count: 24)
                    }
                    hapticSelectionTrigger += 1
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.body.weight(.medium))
                            .frame(width: 44, height: 44)
                            .background(TapeNoteTheme.subtleFill, in: Circle())
                        Text("Reset")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)
                .disabled(elapsedSeconds == 0)
                .opacity(elapsedSeconds == 0 ? 0.4 : 1.0)
                .accessibilityLabel("Reset recording timer")

                // Pause / Resume Sculptural Trigger
                Button {
                    withAnimation(.snappy(duration: 0.22)) {
                        isRecording.toggle()
                    }
                    hapticImpactTrigger += 1
                } label: {
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .stroke(TapeNoteTheme.hairline.opacity(0.45), lineWidth: 2.5)
                                .frame(width: 64, height: 64)

                            if isRecording {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(TapeNoteTheme.vermilion)
                                    .frame(width: 24, height: 24)
                            } else {
                                Circle()
                                    .fill(TapeNoteTheme.vermilion)
                                    .frame(width: 48, height: 48)
                            }
                        }
                        Text(isRecording ? "Pause" : "Record")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isRecording ? "Pause recording" : "Resume recording")

                // Balance spacer visual cue (Environment quick badge)
                VStack(spacing: 4) {
                    Image(systemName: environment.symbolName)
                        .font(.body.weight(.medium))
                        .foregroundStyle(environment.inkColor)
                        .frame(width: 44, height: 44)
                        .background(environment.inkColor.opacity(0.12), in: Circle())
                    Text(environment.displayName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .accessibilityHidden(true)
            }
            .padding(.top, 2)
        }
        .padding(20)
        .background(TapeNoteTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(TapeNoteTheme.hairline.opacity(0.22), lineWidth: 0.5)
        )
    }

    // MARK: - Metadata Form Section

    private var metadataFormSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tape Details")
                .font(.headline)
                .foregroundStyle(.primary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                formRow(label: "Title") {
                    TextField("Untitled Field Tape", text: $title)
                        .focused($focusedField, equals: .title)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .location }
                }

                Divider().padding(.leading, 16)

                formRow(label: "Location") {
                    TextField("e.g., Harbor Pier, Hamburg", text: $location)
                        .focused($focusedField, equals: .location)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .notes }
                }

                Divider().padding(.leading, 16)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Acoustic Environment")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(AcousticEnvironment.allCases) { env in
                            let isSelected = environment == env
                            Button {
                                withAnimation(.snappy(duration: 0.2)) {
                                    environment = env
                                }
                                hapticSelectionTrigger += 1
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: env.symbolName)
                                        .font(.caption.weight(.semibold))
                                    Text(env.displayName)
                                        .font(.subheadline.weight(isSelected ? .semibold : .medium))
                                    Spacer()
                                }
                                .foregroundStyle(isSelected ? Color(.systemBackground) : .primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(
                                    isSelected
                                        ? AnyShapeStyle(env.inkColor)
                                        : AnyShapeStyle(TapeNoteTheme.subtleFill),
                                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                        }
                    }
                }
                .padding(16)

                Divider().padding(.leading, 16)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Field Notes")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    TextField("Mic placement, ambience, weather cues…", text: $notes, axis: .vertical)
                        .lineLimit(3...5)
                        .focused($focusedField, equals: .notes)
                        .font(.subheadline)
                }
                .padding(16)
            }
            .background(TapeNoteTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(TapeNoteTheme.hairline.opacity(0.22), lineWidth: 0.5)
            )
        }
    }

    private func formRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            content()
                .font(.body)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    // MARK: - Bottom Save Bar

    private var bottomSaveBar: some View {
        Button {
            saveRecording()
        } label: {
            Label("Save to Library", systemImage: "checkmark")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(TapeNoteTheme.vermilion, in: Capsule())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }

    // MARK: - Meter Simulation & Save

    private func updateSimulatedMeters() {
        let phase = Double(tickCount) * 0.42
        let nextLevels: [Double] = (0..<meterLevels.count).map { idx in
            let waveA = sin(phase + Double(idx) * 0.38) * 0.30
            let waveB = cos(phase * 1.6 - Double(idx) * 0.24) * 0.20
            let jitter = Double.random(in: -0.12...0.16)
            return min(0.96, max(0.08, 0.44 + waveA + waveB + jitter))
        }
        meterLevels = nextLevels
        if !nextLevels.isEmpty {
            let avg = nextLevels.reduce(0, +) / Double(nextLevels.count)
            capturedSamples.append(avg)
            if capturedSamples.count > 96 {
                capturedSamples.removeFirst()
            }
        }
    }

    private func saveRecording() {
        hapticImpactTrigger += 1
        let duration = max(12, elapsedSeconds.rounded())
        let samples: [Double]? = capturedSamples.count >= 48 ? capturedSamples : nil
        store.addRecording(
            title: title,
            location: location,
            environment: environment,
            duration: duration,
            notes: notes,
            tags: [environment.rawValue, "field"],
            waveformSamples: samples
        )
        dismiss()
    }
}
