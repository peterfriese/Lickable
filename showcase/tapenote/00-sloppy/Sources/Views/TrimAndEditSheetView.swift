import SwiftUI

struct TrimAndEditSheetView: View {
    @Bindable var store: RecordingStore
    let recording: FieldRecording
    @Environment(\.dismiss) private var dismiss

    @State private var title: String
    @State private var location: String
    @State private var environment: AcousticEnvironment
    @State private var notes: String
    @State private var tagsText: String
    @State private var trimStart: TimeInterval
    @State private var trimEnd: TimeInterval

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case title
        case location
        case tags
        case notes
    }

    init(store: RecordingStore, recording: FieldRecording) {
        self.store = store
        self.recording = recording
        _title = State(initialValue: recording.title)
        _location = State(initialValue: recording.location)
        _environment = State(initialValue: recording.environment)
        _notes = State(initialValue: recording.notes)
        _tagsText = State(initialValue: recording.tags.joined(separator: ", "))
        _trimStart = State(initialValue: 0)
        _trimEnd = State(initialValue: recording.duration)
    }

    private var trimmedDuration: TimeInterval {
        max(0, trimEnd - trimStart)
    }

    private var parsedTags: [String] {
        tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var isTrimActive: Bool {
        trimStart > 0.05 || trimEnd < (recording.duration - 0.05)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    trimCard
                    metadataCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .background(TapeNotePalette.canvasBackground.ignoresSafeArea())
            .navigationTitle("Trim & Edit")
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
                        saveChanges()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Save Changes")
                                .fontWeight(.bold)
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(TapeNotePalette.primaryActionGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: Color.purple.opacity(0.32), radius: 10, y: 4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial)
                }
            }
        }
    }

    private var trimCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Trim Bounds", systemImage: "scissors")
                    .font(.headline.weight(.bold))
                Spacer()
                Text("Kept: \(TimecodeFormatter.formatCompact(trimmedDuration))")
                    .font(.caption.monospacedDigit().weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(environment.badgeGradient, in: Capsule())
            }

            TrimWaveformPreview(
                samples: recording.waveformSamples,
                duration: recording.duration,
                trimStart: trimStart,
                trimEnd: trimEnd,
                accentGradient: environment.badgeGradient
            )
            .padding(10)
            .background(environment.primaryColor.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Start Bound")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(TimecodeFormatter.formatPrecise(trimStart))
                            .font(.caption.monospacedDigit().weight(.bold))
                            .foregroundStyle(.indigo)
                    }
                    Slider(
                        value: Binding(
                            get: { trimStart },
                            set: { newValue in
                                trimStart = min(newValue, max(0, trimEnd - 1.0))
                            }
                        ),
                        in: 0...max(1, recording.duration - 1.0)
                    )
                    .tint(.indigo)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("End Bound")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(TimecodeFormatter.formatPrecise(trimEnd))
                            .font(.caption.monospacedDigit().weight(.bold))
                            .foregroundStyle(.pink)
                    }
                    Slider(
                        value: Binding(
                            get: { trimEnd },
                            set: { newValue in
                                trimEnd = max(newValue, min(recording.duration, trimStart + 1.0))
                            }
                        ),
                        in: min(1, recording.duration)...max(1, recording.duration)
                    )
                    .tint(.pink)
                }
            }

            if isTrimActive {
                HStack {
                    Label("Markers outside bounds will be removed automatically.", systemImage: "info.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Reset") {
                        trimStart = 0
                        trimEnd = recording.duration
                    }
                    .font(.caption.weight(.bold))
                }
            }
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.indigo.opacity(0.16), lineWidth: 1)
        )
    }

    private var metadataCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Title")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                TextField("Recording title", text: $title)
                    .focused($focusedField, equals: .title)
                    .padding(12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Location")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                TextField("Location", text: $location)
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
                Text("Tags (comma separated)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                TextField("rain, binaural, outdoor", text: $tagsText)
                    .focused($focusedField, equals: .tags)
                    .padding(12)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                if !parsedTags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(parsedTags, id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(TapeNotePalette.tagColor(for: tag), in: Capsule())
                            }
                        }
                    }
                    .padding(.top, 2)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Notes")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                TextEditor(text: $notes)
                    .focused($focusedField, equals: .notes)
                    .frame(minHeight: 96)
                    .padding(8)
                    .scrollContentBackground(.hidden)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.purple.opacity(0.16), lineWidth: 1)
        )
    }

    private func saveChanges() {
        store.updateRecording(
            id: recording.id,
            title: title,
            location: location,
            environment: environment,
            notes: notes,
            tags: parsedTags
        )
        if isTrimActive {
            store.applyTrim(recordingID: recording.id, start: trimStart, end: trimEnd)
        }
        dismiss()
    }
}
