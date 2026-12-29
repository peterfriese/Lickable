import Foundation
import Testing
@testable import TapeNote

@MainActor
@Suite("TapeNote Locked Behavioral Contract")
struct TapeNoteTests {

    @Test("Sample library seeds 8 rich recordings with waveforms and markers")
    func sampleLibrarySeeding() {
        let store = RecordingStore()
        #expect(store.recordings.count == 8)
        #expect(store.pinnedCount == 3)
        #expect(store.totalMarkerCount >= 14)
        #expect(store.totalDuration > 1800)
        for rec in store.recordings {
            #expect(rec.waveformSamples.count >= 48)
            #expect(rec.duration >= 60)
        }
    }

    @Test("Environment filter and search query narrow results accurately")
    func filteringAndSearch() {
        let store = RecordingStore()
        store.selectedEnvironment = .nature
        #expect(store.filteredRecordings.count == 2)

        store.selectedEnvironment = nil
        store.searchQuery = "shibuya"
        #expect(store.filteredRecordings.count == 1)
        #expect(store.filteredRecordings.first?.title == "Shibuya Rain Underpass")

        store.searchQuery = "binaural"
        #expect(store.filteredRecordings.count == 1)
    }

    @Test("Adding a new recording prepends it and selects it for playback")
    func addingRecording() {
        let store = RecordingStore()
        let beforeCount = store.recordings.count
        let added = store.addRecording(
            title: "Subway Busker Cello",
            location: "Alexanderplatz, Berlin",
            environment: .urban,
            duration: 92,
            notes: "Deep reverb in tile corridor",
            tags: ["cello", "subway"]
        )
        #expect(store.recordings.count == beforeCount + 1)
        #expect(store.recordings.first?.id == added.id)
        #expect(store.activeRecordingID == added.id)
        #expect(added.waveformSamples.count >= 48)
    }

    @Test("Pinning toggles state accurately")
    func togglePin() {
        let store = RecordingStore()
        let target = store.recordings[2]
        let initial = target.isPinned
        store.togglePin(for: target.id)
        #expect(store.recording(withID: target.id)?.isPinned == !initial)
    }

    @Test("Deleting a recording supports full Undo restoration at original index")
    func deleteAndUndo() {
        let store = RecordingStore()
        let target = store.recordings[1]
        let originalCount = store.recordings.count
        store.deleteRecording(id: target.id)
        #expect(store.recordings.count == originalCount - 1)
        #expect(store.canUndoDelete == true)
        #expect(store.recording(withID: target.id) == nil)

        let restored = store.undoLastDelete()
        #expect(restored == true)
        #expect(store.recordings.count == originalCount)
        #expect(store.recordings[1].id == target.id)
        #expect(store.canUndoDelete == false)
    }

    @Test("Playback seeking and skipping clamp strictly within recording bounds")
    func playbackSeekAndSkip() {
        let store = RecordingStore()
        let rec = store.recordings[0]
        store.selectRecording(rec.id)
        store.seek(to: -25)
        #expect(store.playbackPosition == 0)

        store.seek(to: rec.duration + 99)
        #expect(store.playbackPosition == rec.duration)

        store.seek(to: 20)
        store.skip(by: -15)
        #expect(store.playbackPosition == 5)

        store.skip(by: 15)
        #expect(store.playbackPosition == 20)
    }

    @Test("Playback speed cycles through all supported speeds")
    func playbackSpeedCycle() {
        let store = RecordingStore()
        #expect(store.playbackSpeed == .normal)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .onePointTwoFive)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .onePointFive)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .double)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .threeQuarter)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .normal)
    }

    @Test("Chapter markers insert sorted by timestamp and delete cleanly")
    func chapterMarkersLifecycle() {
        let store = RecordingStore()
        let rec = store.recordings[0]
        let initialMarkers = rec.markers.count
        let added = store.addMarker(title: "Mid-rain pause", at: 50, to: rec.id)
        #expect(added != nil)

        let updated = store.recording(withID: rec.id)!
        #expect(updated.markers.count == initialMarkers + 1)
        let timestamps = updated.markers.map(\.timestamp)
        #expect(timestamps == timestamps.sorted())

        if let markerID = added?.id {
            store.removeMarker(markerID: markerID, from: rec.id)
            #expect(store.recording(withID: rec.id)?.markers.count == initialMarkers)
        }
    }

    @Test("Trimming slices duration, waveform, and shifts surviving markers")
    func trimRecording() {
        let store = RecordingStore()
        let rec = store.recordings[0] // duration 214, markers at 18, 94, 162
        let invalid = store.applyTrim(recordingID: rec.id, start: 50, end: 50.5)
        #expect(invalid == false)

        let valid = store.applyTrim(recordingID: rec.id, start: 50, end: 170)
        #expect(valid == true)
        let trimmed = store.recording(withID: rec.id)!
        #expect(abs(trimmed.duration - 120) < 0.01)
        // Markers 94 -> 44 and 162 -> 112 survive; marker 18 is dropped
        #expect(trimmed.markers.count == 2)
        #expect(abs(trimmed.markers[0].timestamp - 44) < 0.01)
        #expect(abs(trimmed.markers[1].timestamp - 112) < 0.01)
        #expect(!trimmed.waveformSamples.isEmpty)
    }

    @Test("Metadata updates preserve waveform and markers")
    func updateMetadata() {
        let store = RecordingStore()
        let rec = store.recordings[2]
        let oldSamples = rec.waveformSamples
        let oldMarkers = rec.markers
        store.updateRecording(
            id: rec.id,
            title: "Prophet-6 Tape Warm-Up (Master)",
            location: "Funkhaus, Berlin",
            environment: .studio,
            notes: "Updated mastering notes",
            tags: ["analog", "master"]
        )
        let updated = store.recording(withID: rec.id)!
        #expect(updated.title == "Prophet-6 Tape Warm-Up (Master)")
        #expect(updated.location == "Funkhaus, Berlin")
        #expect(updated.tags == ["analog", "master"])
        #expect(updated.waveformSamples == oldSamples)
        #expect(updated.markers == oldMarkers)
    }

    @Test("Timecode formatter formats precise and compact timestamps")
    func timecodeFormatting() {
        #expect(TimecodeFormatter.formatPrecise(0) == "00:00.0")
        #expect(TimecodeFormatter.formatPrecise(84.3) == "01:24.3")
        #expect(TimecodeFormatter.formatCompact(214) == "3:34")
    }
}
