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
    @State private var meterLevels: [Double] = Array(repeating: 0.15, count: 24)
    @State private var capturedSamples: [Double] = []
    @State private var tickCount: Int = 0

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case title
        case location
        case notes
    }

    private var peakDecibels: Int {
        let peak = meterLevels.max() ?? 0.1
        return Int(-48 + peak * 46)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    liveRecorderCard
                    levelMeterCard
                    metadataCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .background(TapeNotePalette.canvasBackground.ignoresSafeArea())
            .navigationTitle("New Field Recording")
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
                VStack(spacing: 0) {
                    Divider()
                    Button {
                        saveRecording()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "waveform.badge.plus")
                            Text("Save Recording")
                                .fontWeight(.bold)
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(TapeNotePalette.primaryActionGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: Color.purple.opacity(0.35), radius: 10, y: 4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial)
                }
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
    }

    private var liveRecorderCard: some View {
        VStack(spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(isRecording ? Color.red : Color.orange)
                        .frame(width: 10, height: 10)
                        .shadow(color: isRecording ? .red : .clear, radius: 5)
                    Text(isRecording ? "REC • 48 kHz STEREO" : "PAUSED")
                        .font(.caption.weight(.bold))
                        .tracking(0.8)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.white.opacity(0.18), in: Capsule())

                Spacer()

                Text("\(peakDecibels) dBFS")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.black.opacity(0.25), in: Capsule())
            }
            .foregroundStyle(.white)

            Text(TimecodeFormatter.formatPrecise(elapsedSeconds))
                .font(.system(size: 52, weight: .heavy, design: .monospaced))
                .foregroundStyle(.white)
                .contentTransition(.numericText())

            HStack(spacing: 14) {
                Button {
                    isRecording.toggle()
                } label: {
                    Label(isRecording ? "Pause" : "Resume", systemImage: isRecording ? "pause.fill" : "record.circle")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(
                            isRecording
                                ? AnyShapeStyle(Color.white.opacity(0.22))
                                : AnyShapeStyle(TapeNotePalette.recordButtonGradient),
                            in: Capsule()
                        )
                }

                Button {
                    elapsedSeconds = 0
                    capturedSamples.removeAll()
                    meterLevels = Array(repeating: 0.12, count: 24)
                } label: {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.black.opacity(0.22), in: Capsule())
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(TapeNotePalette.heroGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.indigo.opacity(0.28), radius: 14, y: 6)
    }

    private var levelMeterCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Live Input Level Meter", systemImage: "chart.bar.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                Spacer()
                Text("AI Wind Filter ON")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.indigo)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.indigo.opacity(0.12), in: Capsule())
            }

            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(meterLevels.enumerated()), id: \.offset) { index, level in
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(meterColor(for: level, index: index))
                        .frame(maxWidth: .infinity)
                        .frame(height: max(8, CGFloat(level) * 76))
                        .animation(.easeOut(duration: 0.1), value: level)
                }
            }
            .frame(height: 80, alignment: .bottom)
            .padding(.horizontal, 8)
            .padding(.vertical, 10)
            .background(Color.black.opacity(0.9), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.indigo.opacity(0.14), lineWidth: 1)
        )
    }

    private var metadataCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Recording Title")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                TextField("e.g., Rain on Harbor Pier", text: $title)
                    .focused($focusedField, equals: .title)
                    .padding(12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Location")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                TextField("e.g., Downtown Station", text: $location)
                    .focused($focusedField, equals: .location)
                    .padding(12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Acoustic Environment")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(AcousticEnvironment.allCases) { env in
                        let isSelected = environment == env
                        Button {
                            environment = env
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: env.symbolName)
                                Text(env.displayName)
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                            .font(.subheadline)
                            .foregroundStyle(isSelected ? .white : env.primaryColor)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(
                                isSelected
                                    ? AnyShapeStyle(env.badgeGradient)
                                    : AnyShapeStyle(env.primaryColor.opacity(0.11)),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Field Notes")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                TextField("Mic placement, ambience notes, acoustic cues...", text: $notes, axis: .vertical)
                    .lineLimit(3...5)
                    .focused($focusedField, equals: .notes)
                    .padding(12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.purple.opacity(0.14), lineWidth: 1)
        )
    }

    private func meterColor(for level: Double, index: Int) -> LinearGradient {
        if level > 0.82 {
            return LinearGradient(colors: [.pink, .red], startPoint: .bottom, endPoint: .top)
        } else if level > 0.55 {
            return LinearGradient(colors: [.orange, .yellow], startPoint: .bottom, endPoint: .top)
        } else {
            let base: Color = index.isMultiple(of: 2) ? .cyan : .mint
            return LinearGradient(colors: [.indigo, base], startPoint: .bottom, endPoint: .top)
        }
    }

    private func updateSimulatedMeters() {
        let phase = Double(tickCount) * 0.45
        let nextLevels: [Double] = (0..<meterLevels.count).map { idx in
            let waveA = sin(phase + Double(idx) * 0.42) * 0.32
            let waveB = cos(phase * 1.7 - Double(idx) * 0.25) * 0.22
            let jitter = Double.random(in: -0.14...0.18)
            return min(0.98, max(0.08, 0.46 + waveA + waveB + jitter))
        }
        meterLevels = nextLevels
        if let avg = nextLevels.isEmpty ? nil : nextLevels.reduce(0, +) / Double(nextLevels.count) {
            capturedSamples.append(avg)
            if capturedSamples.count > 96 {
                capturedSamples.removeFirst()
            }
        }
    }

    private func saveRecording() {
        let duration = max(12, elapsedSeconds.rounded())
        let samples: [Double]?
        if capturedSamples.count >= 48 {
            samples = capturedSamples
        } else {
            samples = nil
        }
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
