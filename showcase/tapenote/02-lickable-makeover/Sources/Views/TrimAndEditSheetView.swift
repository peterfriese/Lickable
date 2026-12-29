import SwiftUI

struct TrimAndEditSheetView: View {
    @Bindable var store: RecordingStore
    let recording: FieldRecording
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var title: String
    @State private var location: String
    @State private var environment: AcousticEnvironment
    @State private var notes: String
    @State private var tagsText: String
    @State private var trimStart: TimeInterval
    @State private var trimEnd: TimeInterval
    @State private var showDiscardConfirmation: Bool = false
    @State private var trimDetentBucket: Int = 0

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

    private var isTitleValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var isTrimActive: Bool {
        trimStart > 0.05 || trimEnd < (recording.duration - 0.05)
    }

    private var hasUnsavedChanges: Bool {
        isTrimActive
            || title.trimmingCharacters(in: .whitespacesAndNewlines) != recording.title.trimmingCharacters(in: .whitespacesAndNewlines)
            || location.trimmingCharacters(in: .whitespacesAndNewlines) != recording.location.trimmingCharacters(in: .whitespacesAndNewlines)
            || environment != recording.environment
            || notes != recording.notes
            || parsedTags != recording.tags
    }

    private var canAdjustTrimBounds: Bool {
        recording.duration > 1.05
    }

    var body: some View {
        NavigationStack {
            Form {
                trimSection
                detailsSection
                notesSection
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Edit Recording")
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
                    .accessibilityHint(hasUnsavedChanges ? "Prompts before discarding unsaved edits" : "Closes the editor")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .fontWeight(.semibold)
                    .disabled(!hasUnsavedChanges || !isTitleValid)
                    .keyboardShortcut("s", modifiers: .command)
                    .accessibilityHint("Applies trim bounds and saves metadata changes")
                }
            }
            .confirmationDialog(
                "Discard Changes?",
                isPresented: $showDiscardConfirmation,
                titleVisibility: .visible
            ) {
                Button("Discard Changes", role: .destructive) {
                    dismiss()
                }
                Button("Keep Editing", role: .cancel) {}
            } message: {
                Text("Your trim bounds and metadata edits will not be saved.")
            }
            .sensoryFeedback(.selection, trigger: trimDetentBucket)
        }
    }

    // MARK: - Trim Section

    private var trimSection: some View {
        Section {
            TrimWaveformPreview(
                samples: recording.waveformSamples,
                duration: recording.duration,
                trimStart: trimStart,
                trimEnd: trimEnd
            )
            .padding(.vertical, 4)

            LabeledContent("Kept Duration") {
                Text(TimecodeFormatter.formatCompact(trimmedDuration))
                    .monospacedDigit()
                    .fontDesign(.monospaced)
                    .contentTransition(.numericText())
                    .foregroundStyle(isTrimActive ? Color.accentColor : .secondary)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.16), value: Int(trimmedDuration.rounded()))
            }

            if canAdjustTrimBounds {
                VStack(alignment: .leading, spacing: 6) {
                    trimBoundHeader(label: "Start", time: trimStart)
                    Slider(
                        value: Binding(
                            get: { trimStart },
                            set: { newValue in
                                let clamped = min(newValue, max(0, trimEnd - 1.0))
                                trimStart = clamped
                                let bucket = Int(clamped / 5)
                                if bucket != trimDetentBucket {
                                    trimDetentBucket = bucket
                                }
                            }
                        ),
                        in: 0...max(1, recording.duration - 1.0)
                    )
                    .accessibilityLabel("Trim start time")
                    .accessibilityValue(TimecodeFormatter.formatAccessible(trimStart, includeTenths: true))
                }

                VStack(alignment: .leading, spacing: 6) {
                    trimBoundHeader(label: "End", time: trimEnd)
                    Slider(
                        value: Binding(
                            get: { trimEnd },
                            set: { newValue in
                                let clamped = max(newValue, min(recording.duration, trimStart + 1.0))
                                trimEnd = clamped
                                let bucket = Int(clamped / 5)
                                if bucket != trimDetentBucket {
                                    trimDetentBucket = bucket
                                }
                            }
                        ),
                        in: min(1, recording.duration)...max(1, recording.duration)
                    )
                    .accessibilityLabel("Trim end time")
                    .accessibilityValue(TimecodeFormatter.formatAccessible(trimEnd, includeTenths: true))
                }
            } else {
                Text("This recording is already at the minimum 1-second duration.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if isTrimActive {
                Button("Reset Trim Bounds") {
                    withAnimation(reduceMotion ? nil : .snappy) {
                        trimStart = 0
                        trimEnd = recording.duration
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .accessibilityHint("Restores trim start and end to the full recording duration")
            }
        } header: {
            Text("Trim")
        } footer: {
            if isTrimActive {
                Text("Chapter markers outside the kept range will be removed when you save.")
            }
        }
    }

    private func trimBoundHeader(label: String, time: TimeInterval) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 8)
                Text(TimecodeFormatter.formatPrecise(time))
                    .font(.footnote.monospacedDigit().weight(.medium))
                    .fontDesign(.monospaced)
                    .contentTransition(.numericText())
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: true, vertical: false)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(TimecodeFormatter.formatPrecise(time))
                    .font(.footnote.monospacedDigit().weight(.medium))
                    .fontDesign(.monospaced)
                    .contentTransition(.numericText())
                    .foregroundStyle(.primary)
            }
        }
    }

    // MARK: - Metadata Section

    private var detailsSection: some View {
        let tagItems = TagDisplayItem.unique(from: parsedTags)

        return Section {
            TextField("Title", text: $title)
                .focused($focusedField, equals: .title)
                .submitLabel(.next)
                .onSubmit { focusedField = .location }

            TextField("Location", text: $location)
                .focused($focusedField, equals: .location)
                .submitLabel(.next)
                .onSubmit { focusedField = .tags }

            Picker("Environment", selection: $environment) {
                ForEach(AcousticEnvironment.allCases) { env in
                    Label(env.displayName, systemImage: env.symbolName)
                        .tag(env)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                TextField("Tags (comma-separated)", text: $tagsText)
                    .focused($focusedField, equals: .tags)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .notes }

                if !tagItems.isEmpty {
                    FlowLayout(spacing: 6, lineSpacing: 6) {
                        ForEach(tagItems) { item in
                            Text("#\(item.label)")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Color(.tertiarySystemFill), in: Capsule())
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Tag preview: \(tagItems.map(\.label).joined(separator: ", "))")
                }
            }
        } header: {
            Text("Details")
        } footer: {
            if !isTitleValid {
                Text("Enter a title to save your changes.")
                    .foregroundStyle(Color.accentColor)
            }
        }
    }

    // MARK: - Notes Section

    private var notesSection: some View {
        Section("Field Notes") {
            TextField("Acoustic notes", text: $notes, axis: .vertical)
                .lineLimit(4...8)
                .focused($focusedField, equals: .notes)
        }
    }

    private func saveChanges() {
        guard isTitleValid else { return }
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
