import SwiftUI

// MARK: - Crate & Filtering

enum Crate: String, CaseIterable, Codable, Identifiable, Sendable {
    case lateNightJazz = "Late Night Jazz"
    case ambientElectronic = "Ambient & Electronic"
    case indieClassics = "Indie Classics"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .lateNightJazz: "moon.stars"
        case .ambientElectronic: "waveform.path"
        case .indieClassics: "guitars"
        }
    }

    var shortName: String {
        switch self {
        case .lateNightJazz: "Jazz"
        case .ambientElectronic: "Ambient"
        case .indieClassics: "Indie"
        }
    }
}

enum CrateFilter: Hashable, Identifiable, Sendable {
    case all
    case crate(Crate)
    case favorites

    static var allFilters: [CrateFilter] {
        [
            .all,
            .crate(.lateNightJazz),
            .crate(.ambientElectronic),
            .crate(.indieClassics),
            .favorites
        ]
    }

    var id: String { title }

    var title: String {
        switch self {
        case .all: "All"
        case .crate(let crate): crate.rawValue
        case .favorites: "Favorites"
        }
    }

    var symbolName: String {
        switch self {
        case .all: "square.grid.2x2"
        case .crate(let crate): crate.symbolName
        case .favorites: "heart.fill"
        }
    }
}

// MARK: - Pressing Format

enum PressingFormat: String, CaseIterable, Codable, Identifiable, Sendable {
    case lp12 = "12\" LP"
    case doubleLP = "2xLP"
    case single7 = "7\" Single"

    var id: String { rawValue }

    var defaultPressingDetails: String {
        switch self {
        case .lp12: "180g Standard Press"
        case .doubleLP: "180g Gatefold 2xLP"
        case .single7: "45 RPM 7\" Single"
        }
    }
}

// MARK: - Track & Side

enum VinylSide: String, CaseIterable, Codable, Identifiable, Sendable {
    case a = "Side A"
    case b = "Side B"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .a: "A"
        case .b: "B"
        }
    }
}

struct Track: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var side: VinylSide
    var number: Int
    var title: String
    var durationSeconds: Int

    init(
        id: UUID = UUID(),
        side: VinylSide,
        number: Int,
        title: String,
        durationSeconds: Int
    ) {
        self.id = id
        self.side = side
        self.number = number
        self.title = title
        self.durationSeconds = durationSeconds
    }

    var formattedDuration: String {
        Track.formatDuration(durationSeconds)
    }

    static func formatDuration(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let mins = clamped / 60
        let secs = clamped % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Procedural Artwork Spec

enum ArtworkMotif: String, CaseIterable, Codable, Identifiable, Sendable {
    case blueNoteSplit = "Modernist Block"
    case airportGrid = "Swiss Grid"
    case spectrumBands = "Spectrum Bands"
    case monolithArcs = "Concentric Arcs"
    case circuitGlyph = "Orbital Glyph"
    case ivoryArch = "Editorial Arch"
    case pacificWave = "Horizon Disc"
    case nocturneLines = "Nocturne Shards"

    var id: String { rawValue }
}

struct ArtworkSpec: Codable, Hashable, Sendable {
    var motif: ArtworkMotif
    var backgroundHex: String
    var primaryHex: String
    var secondaryHex: String
    var inkHex: String
    var catalogCode: String

    var backgroundColor: Color { Color(hex: backgroundHex) }
    var primaryColor: Color { Color(hex: primaryHex) }
    var secondaryColor: Color { Color(hex: secondaryHex) }
    var inkColor: Color { Color(hex: inkHex) }

    static let curatedPalettes: [(name: String, bg: String, primary: String, secondary: String, ink: String)] = [
        ("Midnight Cobalt", "#102138", "#2B6CB0", "#89B4E0", "#F3EFE6"),
        ("Impulse Ochre", "#191512", "#D95D24", "#E9A94D", "#F7F1E5"),
        ("Editorial Ivory", "#EFE9DC", "#2A2522", "#B58D54", "#1F1B18"),
        ("Pacific Slate", "#173242", "#4BA3C7", "#E6B655", "#F5F2EB"),
        ("Acid Mint", "#121716", "#58C9A3", "#2A5B4F", "#E8F5F0"),
        ("Prism Crimson", "#171418", "#E04F33", "#F0B63A", "#FAF6EE"),
        ("Swiss Paper", "#E9E6DF", "#2E5B88", "#9AA8B5", "#1A1E24"),
        ("Nocturne Cyan", "#0E1318", "#4A7A8C", "#253844", "#DDE6EC")
    ]

    static func generated(for title: String, artist: String, crate: Crate, year: Int, motif: ArtworkMotif? = nil, paletteIndex: Int? = nil) -> ArtworkSpec {
        let seed = abs((title + artist + "\(year)").unicodeScalars.reduce(17) { ($0 &* 31) &+ Int($1.value) })
        let allMotifs = ArtworkMotif.allCases
        let chosenMotif = motif ?? allMotifs[seed % allMotifs.count]

        let defaultIndex: Int = switch crate {
        case .lateNightJazz: [0, 1, 3][seed % 3]
        case .ambientElectronic: [4, 6, 7][seed % 3]
        case .indieClassics: [2, 5, 1][seed % 3]
        }
        let palette = curatedPalettes[(paletteIndex ?? defaultIndex) % curatedPalettes.count]

        let prefix: String = switch crate {
        case .lateNightJazz: "JZ"
        case .ambientElectronic: "AE"
        case .indieClassics: "IC"
        }
        let code = String(format: "%@-%02d%02d", prefix, year % 100, (seed % 89) + 10)

        return ArtworkSpec(
            motif: chosenMotif,
            backgroundHex: palette.bg,
            primaryHex: palette.primary,
            secondaryHex: palette.secondary,
            inkHex: palette.ink,
            catalogCode: code
        )
    }
}

// MARK: - Vinyl Record

struct VinylRecord: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var title: String
    var artist: String
    var year: Int
    var label: String
    var genre: String
    var crate: Crate
    var format: PressingFormat
    var pressingInfo: String
    var spinCount: Int
    var isFavorite: Bool
    var notes: String
    var tracks: [Track]
    var artwork: ArtworkSpec
    var dateAdded: Date

    init(
        id: UUID = UUID(),
        title: String,
        artist: String,
        year: Int,
        label: String,
        genre: String,
        crate: Crate,
        format: PressingFormat,
        pressingInfo: String,
        spinCount: Int = 0,
        isFavorite: Bool = false,
        notes: String = "",
        tracks: [Track],
        artwork: ArtworkSpec,
        dateAdded: Date = .now
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.year = year
        self.label = label
        self.genre = genre
        self.crate = crate
        self.format = format
        self.pressingInfo = pressingInfo
        self.spinCount = spinCount
        self.isFavorite = isFavorite
        self.notes = notes
        self.tracks = tracks
        self.artwork = artwork
        self.dateAdded = dateAdded
    }

    var sideATracks: [Track] {
        tracks.filter { $0.side == .a }.sorted { $0.number < $1.number }
    }

    var sideBTracks: [Track] {
        tracks.filter { $0.side == .b }.sorted { $0.number < $1.number }
    }

    var orderedTracks: [Track] {
        sideATracks + sideBTracks
    }

    func totalDuration(for side: VinylSide) -> Int {
        tracks.filter { $0.side == side }.reduce(0) { $0 + $1.durationSeconds }
    }

    var totalDurationSeconds: Int {
        tracks.reduce(0) { $0 + $1.durationSeconds }
    }

    var formattedTotalDuration: String {
        let mins = totalDurationSeconds / 60
        return "\(mins) min"
    }

    func matches(searchText: String) -> Bool {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return true }
        return title.localizedStandardContains(query)
            || artist.localizedStandardContains(query)
            || label.localizedStandardContains(query)
            || genre.localizedStandardContains(query)
            || pressingInfo.localizedStandardContains(query)
    }

    func matches(filter: CrateFilter) -> Bool {
        switch filter {
        case .all: true
        case .crate(let target): crate == target
        case .favorites: isFavorite
        }
    }

    static func defaultTracks(for format: PressingFormat) -> [Track] {
        switch format {
        case .single7:
            return [
                Track(side: .a, number: 1, title: "Title Track (A-Side)", durationSeconds: 228),
                Track(side: .b, number: 1, title: "B-Side Dub / Instrumental", durationSeconds: 254)
            ]
        case .lp12:
            return [
                Track(side: .a, number: 1, title: "Opening Movement", durationSeconds: 264),
                Track(side: .a, number: 2, title: "First Groove", durationSeconds: 238),
                Track(side: .a, number: 3, title: "Inner Sleeve", durationSeconds: 312),
                Track(side: .b, number: 1, title: "Flip Side", durationSeconds: 285),
                Track(side: .b, number: 2, title: "Late Press", durationSeconds: 247),
                Track(side: .b, number: 3, title: "Runout Groove", durationSeconds: 334)
            ]
        case .doubleLP:
            return [
                Track(side: .a, number: 1, title: "Overture (Side I)", durationSeconds: 315),
                Track(side: .a, number: 2, title: "Deep Cut", durationSeconds: 294),
                Track(side: .a, number: 3, title: "Analog Drift", durationSeconds: 348),
                Track(side: .a, number: 4, title: "Interlude", durationSeconds: 186),
                Track(side: .b, number: 1, title: "Second Wind (Side II)", durationSeconds: 302),
                Track(side: .b, number: 2, title: "Warm Tape", durationSeconds: 278),
                Track(side: .b, number: 3, title: "Night Session", durationSeconds: 365),
                Track(side: .b, number: 4, title: "Closing Fade", durationSeconds: 410)
            ]
        }
    }
}

// MARK: - Color Hex Utility

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: Double
        if cleaned.count == 6 {
            r = Double((int >> 16) & 0xFF) / 255.0
            g = Double((int >> 8) & 0xFF) / 255.0
            b = Double(int & 0xFF) / 255.0
        } else {
            r = 0.2
            g = 0.2
            b = 0.25
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}
