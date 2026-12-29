import Foundation
import Observation

@MainActor
@Observable
public final class RecordingStore {
    public var recordings: [FieldRecording]
    public var selectedEnvironment: AcousticEnvironment? = nil
    public var searchQuery: String = ""
    public var activeRecordingID: UUID?
    public var isPlaying: Bool = false
    public var playbackPosition: TimeInterval = 0
    public var playbackSpeed: PlaybackSpeed = .normal

    private struct DeletedRecordingSnapshot {
        let recording: FieldRecording
        let index: Int
        let wasActive: Bool
        let previousPlaybackPosition: TimeInterval
    }

    private var deletedSnapshots: [DeletedRecordingSnapshot] = []
    public private(set) var deleteRevision: Int = 0

    public init(recordings: [FieldRecording] = RecordingStore.sampleLibrary()) {
        self.recordings = recordings
        self.activeRecordingID = recordings.first?.id
    }

    public var canUndoDelete: Bool {
        !deletedSnapshots.isEmpty
    }

    public var lastDeletedTitle: String? {
        deletedSnapshots.last?.recording.title
    }

    public var lastDeletedID: UUID? {
        deletedSnapshots.last?.recording.id
    }

    public var activeRecording: FieldRecording? {
        guard let activeRecordingID else { return nil }
        return recordings.first { $0.id == activeRecordingID }
    }

    public var filteredRecordings: [FieldRecording] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return recordings.filter { item in
            if let env = selectedEnvironment, item.environment != env {
                return false
            }
            if query.isEmpty {
                return true
            }
            return item.title.lowercased().contains(query)
                || item.location.lowercased().contains(query)
                || item.notes.lowercased().contains(query)
                || item.tags.contains { $0.lowercased().contains(query) }
        }
    }

    public var totalDuration: TimeInterval {
        recordings.reduce(0) { $0 + $1.duration }
    }

    public var pinnedCount: Int {
        recordings.filter(\.isPinned).count
    }

    public var totalMarkerCount: Int {
        recordings.reduce(0) { $0 + $1.markers.count }
    }

    public func recording(withID id: UUID) -> FieldRecording? {
        recordings.first { $0.id == id }
    }

    public func selectRecording(_ id: UUID) {
        guard recordings.contains(where: { $0.id == id }) else { return }
        if activeRecordingID != id {
            activeRecordingID = id
            playbackPosition = 0
        }
    }

    public func togglePlayback() {
        if activeRecordingID == nil {
            activeRecordingID = recordings.first?.id
        }
        guard let active = activeRecording else {
            isPlaying = false
            return
        }
        if playbackPosition >= active.duration {
            playbackPosition = 0
        }
        isPlaying.toggle()
    }

    public func seek(to seconds: TimeInterval) {
        guard let active = activeRecording else {
            playbackPosition = 0
            return
        }
        playbackPosition = min(max(0, seconds), active.duration)
    }

    public func skip(by delta: TimeInterval) {
        seek(to: playbackPosition + delta)
    }

    public func advancePlayback(by dt: TimeInterval) {
        guard isPlaying, let active = activeRecording else { return }
        let next = playbackPosition + (dt * playbackSpeed.rawValue)
        if next >= active.duration {
            playbackPosition = active.duration
            isPlaying = false
        } else {
            playbackPosition = next
        }
    }

    public func cyclePlaybackSpeed() {
        playbackSpeed = playbackSpeed.next()
    }

    public func togglePin(for id: UUID) {
        guard let idx = recordings.firstIndex(where: { $0.id == id }) else { return }
        recordings[idx].isPinned.toggle()
    }

    @discardableResult
    public func addRecording(
        title: String,
        location: String,
        environment: AcousticEnvironment,
        duration: TimeInterval,
        notes: String = "",
        tags: [String] = [],
        waveformSamples: [Double]? = nil,
        sampleRateHz: Int = 48_000
    ) -> FieldRecording {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = cleanTitle.isEmpty ? "Untitled Field Tape" : cleanTitle
        let samples = (waveformSamples?.isEmpty == false)
            ? waveformSamples!
            : TimecodeFormatter.generateWaveform(seed: recordings.count + 41, count: 84)
        let newRec = FieldRecording(
            title: resolvedTitle,
            location: location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Local Capture" : location,
            recordedAt: Date(),
            duration: max(1, duration),
            environment: environment,
            notes: notes,
            tags: tags,
            waveformSamples: samples,
            markers: [],
            isPinned: false,
            sampleRateHz: sampleRateHz
        )
        recordings.insert(newRec, at: 0)
        activeRecordingID = newRec.id
        playbackPosition = 0
        isPlaying = false
        return newRec
    }

    public func deleteRecording(id: UUID) {
        guard let idx = recordings.firstIndex(where: { $0.id == id }) else { return }
        let removed = recordings.remove(at: idx)
        let wasActive = activeRecordingID == id
        let prevPosition = wasActive ? playbackPosition : 0
        deletedSnapshots.append(
            DeletedRecordingSnapshot(
                recording: removed,
                index: idx,
                wasActive: wasActive,
                previousPlaybackPosition: prevPosition
            )
        )
        deleteRevision += 1
        if wasActive {
            activeRecordingID = recordings.first?.id
            playbackPosition = 0
            isPlaying = false
        }
    }

    @discardableResult
    public func undoLastDelete() -> Bool {
        guard let snap = deletedSnapshots.popLast() else { return false }
        let insertIndex = min(snap.index, recordings.count)
        recordings.insert(snap.recording, at: insertIndex)
        if snap.wasActive || activeRecordingID == nil {
            activeRecordingID = snap.recording.id
            playbackPosition = snap.wasActive ? min(snap.previousPlaybackPosition, snap.recording.duration) : 0
            isPlaying = false
        }
        return true
    }

    @discardableResult
    public func addMarker(title: String, at timestamp: TimeInterval? = nil, to recordingID: UUID) -> ChapterMarker? {
        guard let idx = recordings.firstIndex(where: { $0.id == recordingID }) else { return nil }
        let rawTime = timestamp ?? (activeRecordingID == recordingID ? playbackPosition : 0)
        let clampedTime = min(max(0, rawTime), recordings[idx].duration)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = cleanTitle.isEmpty ? "Marker \(recordings[idx].markers.count + 1)" : cleanTitle
        let marker = ChapterMarker(timestamp: clampedTime, title: label)
        recordings[idx].markers.append(marker)
        recordings[idx].markers.sort { $0.timestamp < $1.timestamp }
        return marker
    }

    public func removeMarker(markerID: UUID, from recordingID: UUID) {
        guard let idx = recordings.firstIndex(where: { $0.id == recordingID }) else { return }
        recordings[idx].markers.removeAll { $0.id == markerID }
    }

    public func updateRecording(
        id: UUID,
        title: String,
        location: String,
        environment: AcousticEnvironment,
        notes: String,
        tags: [String]
    ) {
        guard let idx = recordings.firstIndex(where: { $0.id == id }) else { return }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanTitle.isEmpty {
            recordings[idx].title = cleanTitle
        }
        recordings[idx].location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        recordings[idx].environment = environment
        recordings[idx].notes = notes
        recordings[idx].tags = tags
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    @discardableResult
    public func applyTrim(recordingID: UUID, start: TimeInterval, end: TimeInterval) -> Bool {
        guard let idx = recordings.firstIndex(where: { $0.id == recordingID }) else { return false }
        let rec = recordings[idx]
        guard start >= 0, end <= rec.duration + 0.001, (end - start) >= 1.0 else {
            return false
        }
        let clampedEnd = min(end, rec.duration)
        let newDuration = clampedEnd - start
        let totalCount = rec.waveformSamples.count
        if totalCount > 4 {
            let startFrac = start / rec.duration
            let endFrac = clampedEnd / rec.duration
            let lo = max(0, min(totalCount - 2, Int((startFrac * Double(totalCount)).rounded(.down))))
            let hi = max(lo + 2, min(totalCount, Int((endFrac * Double(totalCount)).rounded(.up))))
            recordings[idx].waveformSamples = Array(rec.waveformSamples[lo..<hi])
        }
        recordings[idx].markers = rec.markers
            .filter { $0.timestamp >= start && $0.timestamp <= clampedEnd }
            .map { ChapterMarker(id: $0.id, timestamp: $0.timestamp - start, title: $0.title) }
            .sorted { $0.timestamp < $1.timestamp }
        recordings[idx].duration = newDuration
        if activeRecordingID == recordingID {
            playbackPosition = min(playbackPosition, newDuration)
        }
        return true
    }

    public static func sampleLibrary() -> [FieldRecording] {
        let now = Date(timeIntervalSince1970: 1_798_369_200) // Fixed reference date for deterministic UI snapshots
        return [
            FieldRecording(
                title: "Shibuya Rain Underpass",
                location: "Tokyo, Japan",
                recordedAt: now.addingTimeInterval(-3_600 * 3),
                duration: 214,
                environment: .urban,
                notes: "Stereo pair tucked under the Yamanote concrete viaduct during heavy downpour. Clean train rumble.",
                tags: ["rain", "binaural", "trains"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 101, count: 96),
                markers: [
                    ChapterMarker(timestamp: 18, title: "Express train overhead"),
                    ChapterMarker(timestamp: 94, title: "Crosswalk chime enters"),
                    ChapterMarker(timestamp: 162, title: "Thunder rolling south")
                ],
                isPinned: true,
                sampleRateHz: 96_000
            ),
            FieldRecording(
                title: "Dawn Chorus — Black Forest",
                location: "Baiersbronn, Germany",
                recordedAt: now.addingTimeInterval(-3_600 * 19),
                duration: 348,
                environment: .nature,
                notes: "5:42 AM mist clearing above spruce canopy. Distant woodpecker enters around two minutes.",
                tags: ["birds", "forest", "dawn"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 202, count: 96),
                markers: [
                    ChapterMarker(timestamp: 42, title: "Robin solo near mic"),
                    ChapterMarker(timestamp: 135, title: "Distant woodpecker"),
                    ChapterMarker(timestamp: 280, title: "Pine breeze swells")
                ],
                isPinned: true,
                sampleRateHz: 96_000
            ),
            FieldRecording(
                title: "Prophet-6 Tape Warm-Up",
                location: "Studio B, Berlin",
                recordedAt: now.addingTimeInterval(-3_600 * 44),
                duration: 165,
                environment: .studio,
                notes: "Dry analog pad through Nagra preamp with subtle tape hiss. Use chord turnaround at 1:12.",
                tags: ["analog", "synth", "pads"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 303, count: 96),
                markers: [
                    ChapterMarker(timestamp: 72, title: "Minor ninth turnaround"),
                    ChapterMarker(timestamp: 128, title: "Filter sweep peak")
                ],
                isPinned: false,
                sampleRateHz: 48_000
            ),
            FieldRecording(
                title: "Grandma's Kitchen Stories",
                location: "Hamburg, Germany",
                recordedAt: now.addingTimeInterval(-3_600 * 78),
                duration: 512,
                environment: .conversation,
                notes: "Oral history over Sunday cardamom cake. Kettle whistles softly in the background.",
                tags: ["family", "archive", "voice"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 404, count: 96),
                markers: [
                    ChapterMarker(timestamp: 64, title: "Harbor winters in 1962"),
                    ChapterMarker(timestamp: 245, title: "First radio in the parlor"),
                    ChapterMarker(timestamp: 410, title: "Recipe secret")
                ],
                isPinned: true,
                sampleRateHz: 48_000
            ),
            FieldRecording(
                title: "Copenhagen Harbor Ferries",
                location: "Nyhavn, Denmark",
                recordedAt: now.addingTimeInterval(-3_600 * 110),
                duration: 189,
                environment: .urban,
                notes: "Electric ferry hum mixed with rigging clatter and bicycle bells along the quay.",
                tags: ["harbor", "ferry", "water"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 505, count: 96),
                markers: [
                    ChapterMarker(timestamp: 55, title: "Ferry docking splash")
                ],
                isPinned: false,
                sampleRateHz: 48_000
            ),
            FieldRecording(
                title: "Kyoto Bamboo Wind",
                location: "Arashiyama, Japan",
                recordedAt: now.addingTimeInterval(-3_600 * 160),
                duration: 276,
                environment: .nature,
                notes: "Dry hollow stalks knocking together in crisp late-afternoon gusts.",
                tags: ["wind", "bamboo", "ambient"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 606, count: 96),
                markers: [
                    ChapterMarker(timestamp: 88, title: "Strong gust resonance"),
                    ChapterMarker(timestamp: 204, title: "Temple bell far away")
                ],
                isPinned: false,
                sampleRateHz: 96_000
            ),
            FieldRecording(
                title: "Nylon Guitar Mic Check",
                location: "Living Room, Munich",
                recordedAt: now.addingTimeInterval(-3_600 * 210),
                duration: 124,
                environment: .studio,
                notes: "Ribbon mic 12 inches off 12th fret. Warm low-mids, zero room slap.",
                tags: ["guitar", "acoustic", "ribbon"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 707, count: 96),
                markers: [
                    ChapterMarker(timestamp: 39, title: "Harmonic riff")
                ],
                isPinned: false,
                sampleRateHz: 96_000
            ),
            FieldRecording(
                title: "Late-Night Espresso Bar",
                location: "Brera, Milan",
                recordedAt: now.addingTimeInterval(-3_600 * 260),
                duration: 242,
                environment: .conversation,
                notes: "Steam wand hiss, porcelain saucers, and warm overlapping Italian chatter.",
                tags: ["cafe", "milan", "ambience"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 808, count: 96),
                markers: [
                    ChapterMarker(timestamp: 31, title: "Double espresso pull"),
                    ChapterMarker(timestamp: 158, title: "Laughter at the bar")
                ],
                isPinned: false,
                sampleRateHz: 48_000
            ),
        ]
    }
}
