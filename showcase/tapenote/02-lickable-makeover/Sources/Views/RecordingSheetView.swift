import Observation
import SwiftUI

/// Granular `@Observable` engine isolating live 60ms VU metering and elapsed timecode
/// from the surrounding `Form` fields so text entry stays 120fps-smooth.
@MainActor
@Observable
private final class LiveRecorderEngine {
    var isRecording: Bool = true
    var elapsedSeconds: TimeInterval = 0
    var meterLevels: [Double] = Array(repeating: 0.14, count: 24)
    var peakHolds: [Double] = Array(repeating: 0.14, count: 24)
    var capturedSamples: [Double] = []
    private var tickCount: Int = 0

    var peakDecibels: Int {
        let peak = meterLevels.max() ?? 0.1
        return Int(-48 + peak * 46)
    }

    var hasCapturedAudio: Bool {
        elapsedSeconds >= 1.0
    }

    func tick(dt: TimeInterval) {
        elapsedSeconds += dt
        tickCount += 1
        let phase = Double(tickCount) * 0.32
        var nextLevels: [Double] = []
        nextLevels.reserveCapacity(meterLevels.count)
        var nextPeaks: [Double] = []
        nextPeaks.reserveCapacity(meterLevels.count)

        for idx in meterLevels.indices {
            let waveA = sin(phase + Double(idx) * 0.38) * 0.30
            let waveB = cos(phase * 1.65 - Double(idx) * 0.24) * 0.22
            let jitter = Double.random(in: -0.10...0.14)
            let target = min(0.98, max(0.08, 0.45 + waveA + waveB + jitter))
            // Smooth ballistic rise & gentle analog decay
            let previous = meterLevels[idx]
            let smoothed = target > previous
                ? previous + (target - previous) * 0.65
                : previous + (target - previous) * 0.28
            nextLevels.append(smoothed)

            let prevPeak = peakHolds[idx]
            let decayedPeak = max(smoothed, prevPeak - 0.018)
            nextPeaks.append(decayedPeak)
        }

        meterLevels = nextLevels
        peakHolds = nextPeaks

        if tickCount.isMultiple(of: 2), !nextLevels.isEmpty {
            let avg = nextLevels.reduce(0, +) / Double(nextLevels.count)
            capturedSamples.append(avg)
            if capturedSamples.count > 96 {
                capturedSamples.removeFirst()
            }
        }
    }

    func reset() {
        elapsedSeconds = 0
        capturedSamples.removeAll()
        meterLevels = Array(repeating: 0.12, count: 24)
        peakHolds = Array(repeating: 0.12, count: 24)
        tickCount = 0
    }
}

struct RecordingSheetView: View {
    @Bindable var store: RecordingStore
    @Environment(\.dismiss) private var dismiss

    @State private var engine = LiveRecorderEngine()
    @State private var title: String = ""
    @State private var location: String = ""
    @State private var environment: AcousticEnvironment = .urban
    @State private var notes: String = ""
    @State private var showDiscardConfirmation: Bool = false
    @State private var saveFeedbackTrigger: Int = 0

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case title
        case location
        case notes
    }

    private var hasUnsavedChanges: Bool {
        engine.hasCapturedAudio
            || !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || environment != .urban
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LiveTapeInstrumentSection(engine: engine)
                }
                detailsSection
                notesSection
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Recording")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(hasUnsavedChanges)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasUnsavedChanges {
                            showDiscardConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                    .accessibilityHint(hasUnsavedChanges ? "Prompts before discarding your recording" : "Closes the recorder")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveRecording()
                    }
                    .fontWeight(.semibold)
                    .keyboardShortcut("s", modifiers: .command)
                    .accessibilityHint("Saves this field tape to your library")
                }
            }
            .confirmationDialog(
                "Discard Recording?",
                isPresented: $showDiscardConfirmation,
                titleVisibility: .visible
            ) {
                Button("Discard Recording", role: .destructive) {
                    dismiss()
                }
                Button("Keep Recording", role: .cancel) {}
            } message: {
                Text("Your captured audio and field notes will not be saved.")
            }
            .sensoryFeedback(.success, trigger: saveFeedbackTrigger)
        }
        .task(id: engine.isRecording) {
            guard engine.isRecording else { return }
            while !Task.isCancelled && engine.isRecording {
                try? await Task.sleep(for: .milliseconds(60))
                guard !Task.isCancelled && engine.isRecording else { break }
                engine.tick(dt: 0.06)
            }
        }
    }

    // MARK: - Metadata Form Sections

    private var detailsSection: some View {
        Section("Details") {
            TextField("Title", text: $title)
                .focused($focusedField, equals: .title)
                .submitLabel(.next)
                .onSubmit { focusedField = .location }

            TextField("Location", text: $location)
                .focused($focusedField, equals: .location)
                .submitLabel(.next)
                .onSubmit { focusedField = .notes }

            Picker("Environment", selection: $environment) {
                ForEach(AcousticEnvironment.allCases) { env in
                    Label(env.displayName, systemImage: env.symbolName)
                        .tag(env)
                }
            }
        }
    }

    private var notesSection: some View {
        Section("Field Notes") {
            TextField(
                "Mic placement, ambience, acoustic cues",
                text: $notes,
                axis: .vertical
            )
            .lineLimit(3...6)
            .focused($focusedField, equals: .notes)
        }
    }

    private func saveRecording() {
        let duration = max(12, engine.elapsedSeconds.rounded())
        let samples: [Double]? = engine.capturedSamples.count >= 48 ? engine.capturedSamples : nil
        store.addRecording(
            title: title,
            location: location,
            environment: environment,
            duration: duration,
            notes: notes,
            tags: [environment.rawValue, "field"],
            waveformSamples: samples
        )
        saveFeedbackTrigger += 1
        dismiss()
    }
}

/// Isolated leaf view for the live Dieter Rams VU meter & timecode instrument.
private struct LiveTapeInstrumentSection: View {
    @Bindable var engine: LiveRecorderEngine

    @State private var resetFeedbackTrigger: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @ScaledMetric(relativeTo: .footnote) private var statusDotSize: CGFloat = 8

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let controlsLayout = isAX
            ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(spacing: 12))

        VStack(spacing: 16) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    recordingStatusBadge(singleLine: true)
                    Spacer(minLength: 8)
                    meterReadoutText(singleLine: true)
                }

                VStack(alignment: .leading, spacing: 4) {
                    recordingStatusBadge(singleLine: false)
                    meterReadoutText(singleLine: false)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(engine.isRecording ? "Recording active" : "Recording paused")
            .accessibilityValue("48 kilohertz, peak \(engine.peakDecibels) dBFS")

            Text(TimecodeFormatter.formatPrecise(engine.elapsedSeconds))
                .font(.largeTitle.weight(.semibold).monospacedDigit())
                .fontDesign(.monospaced)
                .foregroundStyle(.primary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .animation(
                    reduceMotion ? nil : .snappy(duration: 0.18),
                    value: Int(engine.elapsedSeconds)
                )
                .accessibilityLabel("Elapsed recording time")
                .accessibilityValue(TimecodeFormatter.formatAccessible(engine.elapsedSeconds, includeTenths: true))

            AcousticVUMeterCanvas(
                levels: engine.meterLevels,
                peakHolds: engine.peakHolds,
                isRecording: engine.isRecording
            )

            controlsLayout {
                pauseResumeButton

                Button {
                    withAnimation(reduceMotion ? nil : .snappy) {
                        engine.reset()
                    }
                    resetFeedbackTrigger += 1
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                        .foregroundStyle(.primary)
                        .frame(minWidth: 48, maxWidth: isAX ? .infinity : nil, minHeight: 48)
                }
                .buttonStyle(.bordered)
                .tint(TapeNoteStyle.instrumentInk)
                .disabled(engine.elapsedSeconds == 0 && engine.capturedSamples.isEmpty)
                .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.6), trigger: resetFeedbackTrigger)
                .accessibilityHint("Clears captured audio and resets the elapsed timer to zero")
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var pauseResumeButton: some View {
        if engine.isRecording {
            Button {
                withAnimation(reduceMotion ? nil : .snappy) {
                    engine.isRecording = false
                }
            } label: {
                Label("Pause", systemImage: "pause.fill")
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.bordered)
            .tint(TapeNoteStyle.instrumentInk)
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: engine.isRecording)
            .accessibilityHint("Pauses live audio capture")
        } else {
            Button {
                withAnimation(reduceMotion ? nil : .snappy) {
                    engine.isRecording = true
                }
            } label: {
                Label("Resume", systemImage: "mic.fill")
                    .foregroundStyle(TapeNoteStyle.onAccentForeground(for: colorScheme))
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.borderedProminent)
            .tint(.accentColor)
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: engine.isRecording)
            .accessibilityHint("Resumes live audio capture")
        }
    }

    private func recordingStatusBadge(singleLine: Bool) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(engine.isRecording ? Color.accentColor : Color.secondary)
                .frame(width: min(statusDotSize, 14), height: min(statusDotSize, 14))
                .accessibilityHidden(true)

            Text(engine.isRecording ? "Recording" : "Paused")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(engine.isRecording ? Color.accentColor : .secondary)
                .fixedSize(horizontal: singleLine, vertical: true)
        }
    }

    private func meterReadoutText(singleLine: Bool) -> some View {
        Text("48 kHz · \(engine.peakDecibels) dBFS")
            .font(.footnote.monospacedDigit())
            .fontDesign(.monospaced)
            .foregroundStyle(.secondary)
            .contentTransition(.numericText())
            .fixedSize(horizontal: singleLine, vertical: true)
    }
}
