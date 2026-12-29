import Foundation
import Observation

@MainActor
@Observable
final class LibraryStore {
    var records: [VinylRecord]
    var selectedCrate: Crate = .all
    var searchText: String = ""
    var viewMode: LibraryViewMode = .grid

    var nowSpinningRecordID: UUID?
    var currentTrackIndex: Int = 0
    var isPlaying: Bool = false
    var elapsedSeconds: Int = 0
    var queue: [QueueEntry]

    var playbackFeedbackCount: Int = 0
    var queueFeedbackCount: Int = 0
    var favoriteFeedbackCount: Int = 0

    @ObservationIgnored
    private var playbackTask: Task<Void, Never>?

    @ObservationIgnored
    private let storageURL: URL

    private struct PersistedLibrary: Codable {
        let records: [VinylRecord]
        let queue: [QueueEntry]
        let nowSpinningRecordID: UUID?
    }

    init() {
        let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory
        let directory = appSupport.appendingPathComponent("Spindle", isDirectory: true)
        self.storageURL = directory.appendingPathComponent("library.json")

        if let data = try? Data(contentsOf: storageURL),
           let decoded = try? JSONDecoder().decode(PersistedLibrary.self, from: data),
           !decoded.records.isEmpty {
            self.records = decoded.records
            self.queue = decoded.queue
            self.nowSpinningRecordID = decoded.nowSpinningRecordID ?? decoded.records.first?.id
        } else {
            self.records = SampleCatalog.records
            self.queue = SampleCatalog.initialQueue
            self.nowSpinningRecordID = SampleCatalog.kindOfBlueID
        }
    }

    var filteredRecords: [VinylRecord] {
        let trimmedQuery = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return records.filter { record in
            let matchesCrate: Bool
            switch selectedCrate {
            case .all:
                matchesCrate = true
            case .favorites:
                matchesCrate = record.isFavorite
            default:
                matchesCrate = record.crate == selectedCrate
            }

            guard matchesCrate else { return false }
            guard !trimmedQuery.isEmpty else { return true }

            return record.title.localizedCaseInsensitiveContains(trimmedQuery)
                || record.artist.localizedCaseInsensitiveContains(trimmedQuery)
                || record.label.localizedCaseInsensitiveContains(trimmedQuery)
                || record.genre.localizedCaseInsensitiveContains(trimmedQuery)
        }
    }

    var nowSpinningRecord: VinylRecord? {
        guard let nowSpinningRecordID else { return nil }
        return records.first { $0.id == nowSpinningRecordID }
    }

    var currentTrack: Track? {
        guard let record = nowSpinningRecord, !record.tracks.isEmpty else { return nil }
        let safeIndex = min(max(0, currentTrackIndex), record.tracks.count - 1)
        return record.tracks[safeIndex]
    }

    var currentTrackPositionLabel: String {
        guard let record = nowSpinningRecord, let track = currentTrack else { return "" }
        let sideTracks = record.tracks.filter { $0.side == track.side }
        return "\(track.side.rawValue) · Track \(track.number) of \(sideTracks.count)"
    }

    var remainingSeconds: Int {
        guard let track = currentTrack else { return 0 }
        return max(0, track.durationSeconds - elapsedSeconds)
    }

    var playbackProgress: Double {
        guard let track = currentTrack, track.durationSeconds > 0 else { return 0 }
        return min(1.0, Double(elapsedSeconds) / Double(track.durationSeconds))
    }

    var resolvedQueue: [ResolvedQueueEntry] {
        queue.compactMap { entry in
            guard let record = records.first(where: { $0.id == entry.recordID }) else {
                return nil
            }
            return ResolvedQueueEntry(id: entry.id, record: record)
        }
    }

    func record(for id: UUID) -> VinylRecord? {
        records.first { $0.id == id }
    }

    func playNow(_ record: VinylRecord, trackIndex: Int = 0) {
        if let index = records.firstIndex(where: { $0.id == record.id }) {
            records[index].spinCount += 1
        }
        nowSpinningRecordID = record.id
        currentTrackIndex = min(max(0, trackIndex), max(0, record.tracks.count - 1))
        elapsedSeconds = 0
        isPlaying = true
        playbackFeedbackCount += 1
        startPlaybackLoop()
        persist()
    }

    func playFromQueue(entryID: UUID) {
        guard let index = queue.firstIndex(where: { $0.id == entryID }) else { return }
        let entry = queue.remove(at: index)
        if let record = record(for: entry.recordID) {
            playNow(record)
        } else {
            persist()
        }
    }

    func togglePlayPause() {
        guard nowSpinningRecord != nil else { return }
        isPlaying.toggle()
        playbackFeedbackCount += 1
        if isPlaying {
            startPlaybackLoop()
        } else {
            stopPlaybackLoop()
        }
    }

    func nextTrack() {
        guard let record = nowSpinningRecord else { return }
        playbackFeedbackCount += 1
        if currentTrackIndex + 1 < record.tracks.count {
            currentTrackIndex += 1
            elapsedSeconds = 0
        } else if !queue.isEmpty {
            let nextEntry = queue.removeFirst()
            if let nextRecord = records.first(where: { $0.id == nextEntry.recordID }) {
                if let idx = records.firstIndex(where: { $0.id == nextRecord.id }) {
                    records[idx].spinCount += 1
                }
                nowSpinningRecordID = nextRecord.id
                currentTrackIndex = 0
                elapsedSeconds = 0
                persist()
            }
        } else {
            currentTrackIndex = 0
            elapsedSeconds = 0
            isPlaying = false
            stopPlaybackLoop()
        }
    }

    func previousTrack() {
        guard nowSpinningRecord != nil else { return }
        playbackFeedbackCount += 1
        if elapsedSeconds > 3 {
            elapsedSeconds = 0
        } else if currentTrackIndex > 0 {
            currentTrackIndex -= 1
            elapsedSeconds = 0
        } else {
            elapsedSeconds = 0
        }
    }

    func addToQueue(_ record: VinylRecord) {
        queue.append(QueueEntry(recordID: record.id))
        queueFeedbackCount += 1
        persist()
    }

    func moveQueueItems(from offsets: IndexSet, to destination: Int) {
        queue.move(fromOffsets: offsets, toOffset: destination)
        persist()
    }

    func removeQueueItems(at offsets: IndexSet) {
        queue.remove(atOffsets: offsets)
        persist()
    }

    func clearQueue() {
        queue.removeAll()
        persist()
    }

    func toggleFavorite(recordID: UUID) {
        guard let index = records.firstIndex(where: { $0.id == recordID }) else { return }
        records[index].isFavorite.toggle()
        favoriteFeedbackCount += 1
        persist()
    }

    func addRecord(_ record: VinylRecord) {
        records.insert(record, at: 0)
        if nowSpinningRecordID == nil {
            nowSpinningRecordID = record.id
            currentTrackIndex = 0
            elapsedSeconds = 0
        }
        persist()
    }

    func deleteRecord(id: UUID) {
        records.removeAll { $0.id == id }
        queue.removeAll { $0.recordID == id }

        if nowSpinningRecordID == id {
            stopPlaybackLoop()
            isPlaying = false
            elapsedSeconds = 0
            currentTrackIndex = 0
            if let firstQueued = queue.first,
               records.contains(where: { $0.id == firstQueued.recordID }) {
                queue.removeFirst()
                nowSpinningRecordID = firstQueued.recordID
            } else {
                nowSpinningRecordID = records.first?.id
            }
        }
        persist()
    }

    private func startPlaybackLoop() {
        stopPlaybackLoop()
        playbackTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, let self, self.isPlaying else { break }
                self.tickPlayback()
            }
        }
    }

    private func stopPlaybackLoop() {
        playbackTask?.cancel()
        playbackTask = nil
    }

    private func tickPlayback() {
        guard let track = currentTrack else {
            isPlaying = false
            stopPlaybackLoop()
            return
        }
        if elapsedSeconds + 1 < track.durationSeconds {
            elapsedSeconds += 1
        } else {
            nextTrack()
        }
    }

    private func persist() {
        let payload = PersistedLibrary(
            records: records,
            queue: queue,
            nowSpinningRecordID: nowSpinningRecordID
        )
        do {
            let directory = storageURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(payload)
            try data.write(to: storageURL, options: [.atomic])
        } catch {
            // Offline persistence failure is non-fatal; in-memory collection remains active.
        }
    }
}
