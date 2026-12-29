import Foundation
import SwiftUI

enum LibraryLayout: String, Codable, CaseIterable, Sendable {
    case grid
    case list
}

struct QueueEntry: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let recordID: UUID

    init(id: UUID = UUID(), recordID: UUID) {
        self.id = id
        self.recordID = recordID
    }
}

private struct PersistedSpindleState: Codable {
    var records: [VinylRecord]
    var queue: [QueueEntry]
    var nowSpinningRecordID: UUID?
    var currentTrackID: UUID?
    var libraryLayout: LibraryLayout
}

@MainActor
@Observable
final class SpindleStore {
    var records: [VinylRecord] = []
    var queue: [QueueEntry] = []

    var nowSpinningRecordID: UUID?
    var currentTrackID: UUID?
    var isPlaying: Bool = false
    var elapsedSeconds: Double = 0

    var libraryLayout: LibraryLayout = .grid {
        didSet { persist() }
    }
    var selectedFilter: CrateFilter = .all
    var searchText: String = ""

    @ObservationIgnored
    private var playbackTask: Task<Void, Never>?

    @ObservationIgnored
    private let storageURL: URL

    init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.storageURL = appSupport
                .appendingPathComponent("Spindle", isDirectory: true)
                .appendingPathComponent("library-state.json")
        }

        if !loadPersistedState() {
            seedInitialState()
            persist()
        }
    }

    // MARK: - Computed Queries

    var filteredRecords: [VinylRecord] {
        records.filter { record in
            record.matches(filter: selectedFilter) && record.matches(searchText: searchText)
        }
    }

    func count(for filter: CrateFilter) -> Int {
        records.filter { $0.matches(filter: filter) }.count
    }

    var totalSpins: Int {
        records.reduce(0) { $0 + $1.spinCount }
    }

    func record(for id: UUID?) -> VinylRecord? {
        guard let id else { return nil }
        return records.first { $0.id == id }
    }

    var nowSpinningRecord: VinylRecord? {
        record(for: nowSpinningRecordID)
    }

    var currentTrack: Track? {
        guard let record = nowSpinningRecord else { return nil }
        if let currentTrackID, let found = record.tracks.first(where: { $0.id == currentTrackID }) {
            return found
        }
        return record.orderedTracks.first
    }

    var currentTrackProgress: Double {
        guard let track = currentTrack, track.durationSeconds > 0 else { return 0 }
        return min(max(elapsedSeconds / Double(track.durationSeconds), 0), 1)
    }

    var queuedItems: [(entry: QueueEntry, record: VinylRecord)] {
        queue.compactMap { entry in
            guard let rec = record(for: entry.recordID) else { return nil }
            return (entry, rec)
        }
    }

    func isQueued(_ record: VinylRecord) -> Bool {
        queue.contains { $0.recordID == record.id }
    }

    func isSpinning(_ record: VinylRecord) -> Bool {
        nowSpinningRecordID == record.id
    }

    // MARK: - Library Mutations

    func addRecord(_ record: VinylRecord) {
        records.insert(record, at: 0)
        if nowSpinningRecordID == nil {
            nowSpinningRecordID = record.id
            currentTrackID = record.orderedTracks.first?.id
            elapsedSeconds = 0
            isPlaying = false
        }
        persist()
    }

    func toggleFavorite(for recordID: UUID) {
        guard let index = records.firstIndex(where: { $0.id == recordID }) else { return }
        records[index].isFavorite.toggle()
        persist()
    }

    func updateNotes(for recordID: UUID, notes: String) {
        guard let index = records.firstIndex(where: { $0.id == recordID }) else { return }
        records[index].notes = notes
        persist()
    }

    func deleteRecord(_ record: VinylRecord) {
        records.removeAll { $0.id == record.id }
        queue.removeAll { $0.recordID == record.id }

        if nowSpinningRecordID == record.id {
            stopPlaybackLoop()
            isPlaying = false
            elapsedSeconds = 0

            if let nextEntry = queue.first, let nextRecord = self.record(for: nextEntry.recordID) {
                queue.removeFirst()
                nowSpinningRecordID = nextRecord.id
                currentTrackID = nextRecord.orderedTracks.first?.id
            } else if let fallback = records.first {
                nowSpinningRecordID = fallback.id
                currentTrackID = fallback.orderedTracks.first?.id
            } else {
                nowSpinningRecordID = nil
                currentTrackID = nil
            }
        }
        persist()
    }

    // MARK: - Playback & Transport

    func playNow(_ record: VinylRecord, startingAt track: Track? = nil) {
        guard let index = records.firstIndex(where: { $0.id == record.id }) else { return }
        records[index].spinCount += 1

        let targetTrack = track ?? records[index].orderedTracks.first
        nowSpinningRecordID = record.id
        currentTrackID = targetTrack?.id
        elapsedSeconds = 0
        isPlaying = true
        startPlaybackLoop()
        persist()
    }

    func playTrack(_ track: Track, in record: VinylRecord) {
        if nowSpinningRecordID == record.id {
            currentTrackID = track.id
            elapsedSeconds = 0
            isPlaying = true
            startPlaybackLoop()
            persist()
        } else {
            playNow(record, startingAt: track)
        }
    }

    func togglePlayPause() {
        if nowSpinningRecord == nil {
            if let first = records.first {
                playNow(first)
            }
            return
        }
        if currentTrackID == nil {
            currentTrackID = nowSpinningRecord?.orderedTracks.first?.id
        }

        isPlaying.toggle()
        if isPlaying {
            startPlaybackLoop()
        } else {
            stopPlaybackLoop()
        }
    }

    func nextTrack() {
        guard let record = nowSpinningRecord else { return }
        let ordered = record.orderedTracks
        guard !ordered.isEmpty else { return }

        if let currentID = currentTrack?.id,
           let idx = ordered.firstIndex(where: { $0.id == currentID }),
           idx + 1 < ordered.count {
            currentTrackID = ordered[idx + 1].id
            elapsedSeconds = 0
            persist()
            return
        }

        // End of record — pull next from listening queue if available
        if let nextEntry = queue.first, let nextRecord = self.record(for: nextEntry.recordID) {
            queue.removeFirst()
            if let recordIndex = records.firstIndex(where: { $0.id == nextRecord.id }) {
                records[recordIndex].spinCount += 1
            }
            nowSpinningRecordID = nextRecord.id
            currentTrackID = nextRecord.orderedTracks.first?.id
            elapsedSeconds = 0
            if isPlaying {
                startPlaybackLoop()
            }
            persist()
            return
        }

        // Loop back to Side A Track 1 and pause cleanly
        currentTrackID = ordered.first?.id
        elapsedSeconds = 0
        isPlaying = false
        stopPlaybackLoop()
        persist()
    }

    func previousTrack() {
        guard let record = nowSpinningRecord else { return }
        let ordered = record.orderedTracks
        guard !ordered.isEmpty else { return }

        if elapsedSeconds > 4 {
            elapsedSeconds = 0
            return
        }

        if let currentID = currentTrack?.id,
           let idx = ordered.firstIndex(where: { $0.id == currentID }),
           idx > 0 {
            currentTrackID = ordered[idx - 1].id
            elapsedSeconds = 0
            persist()
        } else {
            elapsedSeconds = 0
        }
    }

    func seek(to fraction: Double) {
        guard let track = currentTrack else { return }
        let clamped = min(max(fraction, 0), 1)
        elapsedSeconds = clamped * Double(track.durationSeconds)
    }

    // MARK: - Queue Management

    func addToQueue(_ record: VinylRecord) {
        queue.append(QueueEntry(recordID: record.id))
        persist()
    }

    func playFromQueue(_ entry: QueueEntry) {
        guard let idx = queue.firstIndex(where: { $0.id == entry.id }),
              let targetRecord = record(for: entry.recordID) else { return }
        queue.remove(at: idx)
        playNow(targetRecord)
    }

    func removeFromQueue(at offsets: IndexSet) {
        queue.remove(atOffsets: offsets)
        persist()
    }

    func removeQueueEntry(_ entry: QueueEntry) {
        queue.removeAll { $0.id == entry.id }
        persist()
    }

    func moveQueueEntries(from source: IndexSet, to destination: Int) {
        queue.move(fromOffsets: source, toOffset: destination)
        persist()
    }

    func clearQueue() {
        queue.removeAll()
        persist()
    }

    // MARK: - Playback Timer

    private func startPlaybackLoop() {
        stopPlaybackLoop()
        playbackTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled, let self, self.isPlaying else { break }
                guard let track = self.currentTrack else {
                    self.isPlaying = false
                    break
                }
                self.elapsedSeconds += 0.25
                if self.elapsedSeconds >= Double(track.durationSeconds) {
                    self.nextTrack()
                }
            }
        }
    }

    private func stopPlaybackLoop() {
        playbackTask?.cancel()
        playbackTask = nil
    }

    // MARK: - Persistence

    private func seedInitialState() {
        let initial = SampleRecords.initialCatalog
        records = initial
        nowSpinningRecordID = SampleRecords.kindOfBlueID
        currentTrackID = initial.first(where: { $0.id == SampleRecords.kindOfBlueID })?.orderedTracks.first?.id
        isPlaying = false
        elapsedSeconds = 0
        queue = [
            QueueEntry(recordID: SampleRecords.musicForAirportsID),
            QueueEntry(recordID: SampleRecords.aLoveSupremeID)
        ]
    }

    private func loadPersistedState() -> Bool {
        guard let data = try? Data(contentsOf: storageURL),
              let decoded = try? JSONDecoder().decode(PersistedSpindleState.self, from: data) else {
            return false
        }

        records = decoded.records
        queue = decoded.queue.filter { entry in
            decoded.records.contains { $0.id == entry.recordID }
        }
        libraryLayout = decoded.libraryLayout

        if let savedID = decoded.nowSpinningRecordID,
           let foundRecord = decoded.records.first(where: { $0.id == savedID }) {
            nowSpinningRecordID = foundRecord.id
            if let savedTrackID = decoded.currentTrackID,
               foundRecord.tracks.contains(where: { $0.id == savedTrackID }) {
                currentTrackID = savedTrackID
            } else {
                currentTrackID = foundRecord.orderedTracks.first?.id
            }
        } else if let first = decoded.records.first {
            nowSpinningRecordID = first.id
            currentTrackID = first.orderedTracks.first?.id
        } else {
            nowSpinningRecordID = nil
            currentTrackID = nil
        }

        isPlaying = false
        elapsedSeconds = 0
        return true
    }

    private func persist() {
        let state = PersistedSpindleState(
            records: records,
            queue: queue,
            nowSpinningRecordID: nowSpinningRecordID,
            currentTrackID: currentTrackID,
            libraryLayout: libraryLayout
        )
        do {
            let folder = storageURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(state)
            try data.write(to: storageURL, options: [.atomic])
        } catch {
            // Silently ignore disk persistence failure in constrained environments
        }
    }
}
