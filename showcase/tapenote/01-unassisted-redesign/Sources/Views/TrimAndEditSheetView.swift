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
    @State private var hapticSelectionTrigger: Int = 0
    @State private var hapticImpactTrigger: Int = 0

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

    private var droppedMarkerCount: Int {
        recording.markers.filter { $0.timestamp < trimStart || $0.timestamp > trimEnd }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    trimInstrumentSection
                    metadataEditorSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(TapeNoteTheme.canvas.ignoresSafeArea())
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
                bottomSaveBar
            }
            .sensoryFeedback(.selection, trigger: hapticSelectionTrigger)
            .sensoryFeedback(.impact(weight: .light), trigger: hapticImpactTrigger)
        }
    }

    // MARK: - Precision Trim Instrument

    private var trimInstrumentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Trim Range")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Spacer()

                if isTrimActive {
                    Button("Reset") {
                        withAnimation(.snappy(duration: 0.22)) {
                            trimStart = 0
                            trimEnd = recording.duration
                        }
                        hapticSelectionTrigger += 1
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(TapeNoteTheme.vermilion)
                }
            }
            .padding(.horizontal, 4)

            VStack(spacing: 16) {
                // Direct-manipulation waveform trim brackets
                InteractiveTrimWaveformView(
                    samples: recording.waveformSamples,
                    duration: recording.duration,
                    markers: recording.markers,
                    trimStart: $trimStart,
                    trimEnd: $trimEnd
                )

                // Precision IN / KEPT / OUT timecode bar
                HStack {
                    trimTimeReadout(label: "IN", value: TimecodeFormatter.formatPrecise(trimStart), alignment: .leading)
                    Spacer()
                    trimTimeReadout(
                        label: "KEPT",
                        value: TimecodeFormatter.formatCompact(trimmedDuration),
                        alignment: .center,
                        accent: isTrimActive ? TapeNoteTheme.vermilion : .primary
                    )
                    Spacer()
                    trimTimeReadout(label: "OUT", value: TimecodeFormatter.formatPrecise(trimEnd), alignment: .trailing)
                }

                Divider().opacity(0.45)

                // Fine adjustment sliders
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        Text("Start")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .frame(width: 36, alignment: .leading)

                        Slider(
                            value: Binding(
                                get: { trimStart },
                                set: { newValue in
                                    trimStart = min(newValue, max(0, trimEnd - 1.0))
                                }
                            ),
                            in: 0...max(1, recording.duration - 1.0)
                        )
                        .tint(TapeNoteTheme.vermilion)
                    }

                    HStack(spacing: 12) {
                        Text("End")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .frame(width: 36, alignment: .leading)

                        Slider(
                            value: Binding(
                                get: { trimEnd },
                                set: { newValue in
                                    trimEnd = max(newValue, min(recording.duration, trimStart + 1.0))
                                }
                            ),
                            in: min(1, recording.duration)...max(1, recording.duration)
                        )
                        .tint(TapeNoteTheme.vermilion)
                    }
                }

                if droppedMarkerCount > 0 {
                    HStack(spacing: 6) {
                        Image(systemName: "bookmark.slash")
                            .font(.caption)
                            .foregroundStyle(TapeNoteTheme.amber)
                        Text(
                            droppedMarkerCount == 1
                                ? "1 chapter marker outside this range will be removed."
                                : "\(droppedMarkerCount) chapter markers outside this range will be removed."
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        Spacer()
                    }
                }
            }
            .padding(16)
            .background(TapeNoteTheme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(TapeNoteTheme.hairline.opacity(0.22), lineWidth: 0.5)
            )
        }
    }

    private func trimTimeReadout(
        label: String,
        value: String,
        alignment: HorizontalAlignment,
        accent: Color = .primary
    ) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.9)
                .foregroundStyle(.tertiary)
            Text(value)
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(accent)
        }
    }

    // MARK: - Metadata Editor Section

    private var metadataEditorSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Metadata")
                .font(.headline)
                .foregroundStyle(.primary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                editorFieldRow(label: "Title") {
                    TextField("Recording title", text: $title)
                        .focused($focusedField, equals: .title)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .location }
                }

                Divider().padding(.leading, 16)

                editorFieldRow(label: "Location") {
                    TextField("Location", text: $location)
                        .focused($focusedField, equals: .location)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .tags }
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

                VStack(alignment: .leading, spacing: 8) {
                    Text("Tags")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)

                    TextField("rain, binaural, trains", text: $tagsText)
                        .font(.body)
                        .textInputAutocapitalization(.never)
                        .focused($focusedField, equals: .tags)

                    if !parsedTags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(parsedTags, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(TapeNoteTheme.subtleFill, in: Capsule())
                                }
                            }
                        }
                    }
                }
                .padding(16)

                Divider().padding(.leading, 16)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Field Notes")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)

                    TextEditor(text: $notes)
                        .focused($focusedField, equals: .notes)
                        .font(.body)
                        .frame(minHeight: 100)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, -4)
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

    private func editorFieldRow<Content: View>(label: String, @ViewBuilder content: () -> Content) -> some View {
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
            saveChanges()
        } label: {
            Text(isTrimActive ? "Apply Trim & Save" : "Save Changes")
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

    private func saveChanges() {
        hapticImpactTrigger += 1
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
