import SwiftUI

enum Crate: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case all = "All"
    case lateNightJazz = "Late Night Jazz"
    case ambientElectronic = "Ambient & Electronic"
    case indieClassics = "Indie Classics"
    case favorites = "Favorites"

    var id: String { rawValue }

    var displayName: String { rawValue }

    var symbolName: String {
        switch self {
        case .all:
            return "opticaldisc"
        case .lateNightJazz:
            return "music.quarternote.3"
        case .ambientElectronic:
            return "waveform"
        case .indieClassics:
            return "guitars"
        case .favorites:
            return "heart"
        }
    }

    static var assignableCrates: [Crate] {
        [.lateNightJazz, .ambientElectronic, .indieClassics]
    }
}

enum PressingFormat: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case lp12 = "12\" LP"
    case lp2x = "2xLP"
    case single7 = "7\" Single"

    var id: String { rawValue }

    var displayName: String { rawValue }
}

enum VinylSide: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case sideA = "Side A"
    case sideB = "Side B"

    var id: String { rawValue }
}

enum LibraryViewMode: String, CaseIterable, Identifiable, Sendable {
    case grid
    case list

    var id: String { rawValue }
}

enum SleeveArtworkStyle: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case blueNoteBlocks = "Modernist Blocks"
    case ambientHorizon = "Horizon Grid"
    case rainbowSpectrum = "Chromatic Bands"
    case impulseStripes = "Vertical Monolith"
    case acidGrid = "Geometric Emblem"
    case classicCrest = "Twin Arcs"
    case pacificPortrait = "Coastal Split"
    case nocturneLines = "Nocturne Bars"

    var id: String { rawValue }

    var displayName: String { rawValue }
}

struct Track: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let number: Int
    let title: String
    let durationSeconds: Int
    let side: VinylSide

    init(
        id: UUID = UUID(),
        number: Int,
        title: String,
        durationSeconds: Int,
        side: VinylSide
    ) {
        self.id = id
        self.number = number
        self.title = title
        self.durationSeconds = durationSeconds
        self.side = side
    }

    var formattedDuration: String {
        TimeFormatting.clockString(from: durationSeconds)
    }
}

struct VinylRecord: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var title: String
    var artist: String
    var year: Int
    var label: String
    var genre: String
    var crate: Crate
    var pressingInfo: String
    var format: PressingFormat
    var spinCount: Int
    var isFavorite: Bool
    var notes: String
    var tracks: [Track]
    var artworkStyle: SleeveArtworkStyle
    var paletteIndex: Int

    init(
        id: UUID = UUID(),
        title: String,
        artist: String,
        year: Int,
        label: String,
        genre: String,
        crate: Crate,
        pressingInfo: String,
        format: PressingFormat,
        spinCount: Int = 0,
        isFavorite: Bool = false,
        notes: String = "",
        tracks: [Track],
        artworkStyle: SleeveArtworkStyle = .blueNoteBlocks,
        paletteIndex: Int = 0
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.year = year
        self.label = label
        self.genre = genre
        self.crate = crate
        self.pressingInfo = pressingInfo
        self.format = format
        self.spinCount = spinCount
        self.isFavorite = isFavorite
        self.notes = notes
        self.tracks = tracks
        self.artworkStyle = artworkStyle
        self.paletteIndex = paletteIndex
    }

    var sideATracks: [Track] {
        tracks.filter { $0.side == .sideA }
    }

    var sideBTracks: [Track] {
        tracks.filter { $0.side == .sideB }
    }

    var totalDurationSeconds: Int {
        tracks.reduce(0) { $0 + $1.durationSeconds }
    }

    var formattedTotalDuration: String {
        let minutes = totalDurationSeconds / 60
        return "\(minutes) min"
    }

    var spinCountLabel: String {
        spinCount == 1 ? "1 spin" : "\(spinCount) spins"
    }
}

struct QueueEntry: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    let recordID: UUID

    init(id: UUID = UUID(), recordID: UUID) {
        self.id = id
        self.recordID = recordID
    }
}

struct ResolvedQueueEntry: Identifiable, Hashable, Sendable {
    let id: UUID
    let record: VinylRecord
}

enum TimeFormatting {
    static func clockString(from totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let minutes = clamped / 60
        let seconds = clamped % 60
        let paddedSeconds = seconds < 10 ? "0\(seconds)" : "\(seconds)"
        return "\(minutes):\(paddedSeconds)"
    }
}
