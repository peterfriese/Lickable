import Foundation

enum SampleCatalog {
    static let kindOfBlueID = UUID(uuidString: "11111111-1111-4111-8111-111111111101")!
    static let musicForAirportsID = UUID(uuidString: "11111111-1111-4111-8111-111111111102")!
    static let inRainbowsID = UUID(uuidString: "11111111-1111-4111-8111-111111111103")!
    static let aLoveSupremeID = UUID(uuidString: "11111111-1111-4111-8111-111111111104")!
    static let selectedAmbientID = UUID(uuidString: "11111111-1111-4111-8111-111111111105")!
    static let rumoursID = UUID(uuidString: "11111111-1111-4111-8111-111111111106")!
    static let chetBakerSingsID = UUID(uuidString: "11111111-1111-4111-8111-111111111107")!
    static let untrueID = UUID(uuidString: "11111111-1111-4111-8111-111111111108")!

    static let records: [VinylRecord] = [
        VinylRecord(
            id: kindOfBlueID,
            title: "Kind of Blue",
            artist: "Miles Davis",
            year: 1959,
            label: "Columbia",
            genre: "Modal Jazz",
            crate: .lateNightJazz,
            pressingInfo: "180g Mono Reissue",
            format: .lp12,
            spinCount: 14,
            isFavorite: true,
            notes: "Dead-quiet RTI pressing cut from the original mono master tapes. Bill Evans's piano intro on \"So What\" blooms right into the room at low midnight volume.",
            tracks: [
                Track(number: 1, title: "So What", durationSeconds: 562, side: .sideA),
                Track(number: 2, title: "Freddie Freeloader", durationSeconds: 586, side: .sideA),
                Track(number: 3, title: "Blue in Green", durationSeconds: 337, side: .sideA),
                Track(number: 1, title: "All Blues", durationSeconds: 693, side: .sideB),
                Track(number: 2, title: "Flamenco Sketches", durationSeconds: 566, side: .sideB)
            ],
            artworkStyle: .blueNoteBlocks,
            paletteIndex: 0
        ),
        VinylRecord(
            id: musicForAirportsID,
            title: "Music for Airports",
            artist: "Brian Eno",
            year: 1978,
            label: "Polydor",
            genre: "Ambient",
            crate: .ambientElectronic,
            pressingInfo: "UK Original Press",
            format: .lp12,
            spinCount: 11,
            isFavorite: true,
            notes: "Original UK Polydor sleeve with light shelf patina. Side A's tape loops reward an uninterrupted Sunday morning coffee listen.",
            tracks: [
                Track(number: 1, title: "1/1", durationSeconds: 990, side: .sideA),
                Track(number: 2, title: "2/1", durationSeconds: 500, side: .sideA),
                Track(number: 1, title: "1/2", durationSeconds: 690, side: .sideB),
                Track(number: 2, title: "2/2", durationSeconds: 360, side: .sideB)
            ],
            artworkStyle: .ambientHorizon,
            paletteIndex: 1
        ),
        VinylRecord(
            id: inRainbowsID,
            title: "In Rainbows",
            artist: "Radiohead",
            year: 2007,
            label: "XL Recordings",
            genre: "Art Rock",
            crate: .indieClassics,
            pressingInfo: "180g Gatefold",
            format: .lp12,
            spinCount: 19,
            isFavorite: true,
            notes: "Warm low-end separation across \"Nude\" and \"Weird Fishes/Arpeggi\". Probably the most played LP on the shelf.",
            tracks: [
                Track(number: 1, title: "15 Step", durationSeconds: 237, side: .sideA),
                Track(number: 2, title: "Bodysnatchers", durationSeconds: 242, side: .sideA),
                Track(number: 3, title: "Nude", durationSeconds: 255, side: .sideA),
                Track(number: 4, title: "Weird Fishes/Arpeggi", durationSeconds: 318, side: .sideA),
                Track(number: 5, title: "All I Need", durationSeconds: 228, side: .sideA),
                Track(number: 1, title: "Faust Arp", durationSeconds: 129, side: .sideB),
                Track(number: 2, title: "Reckoner", durationSeconds: 290, side: .sideB),
                Track(number: 3, title: "House of Cards", durationSeconds: 328, side: .sideB),
                Track(number: 4, title: "Jigsaw Falling into Place", durationSeconds: 249, side: .sideB),
                Track(number: 5, title: "Videotape", durationSeconds: 279, side: .sideB)
            ],
            artworkStyle: .rainbowSpectrum,
            paletteIndex: 2
        ),
        VinylRecord(
            id: aLoveSupremeID,
            title: "A Love Supreme",
            artist: "John Coltrane",
            year: 1965,
            label: "Impulse!",
            genre: "Spiritual Jazz",
            crate: .lateNightJazz,
            pressingInfo: "Acoustic Sounds 180g",
            format: .lp12,
            spinCount: 9,
            isFavorite: false,
            notes: "Stoughton tip-on gatefold jacket with lush varnish. Elvin Jones's cymbals on \"Resolution\" have extraordinary air and transient snap.",
            tracks: [
                Track(number: 1, title: "Part I: Acknowledgement", durationSeconds: 462, side: .sideA),
                Track(number: 2, title: "Part II: Resolution", durationSeconds: 439, side: .sideA),
                Track(number: 1, title: "Part III: Pursuance", durationSeconds: 641, side: .sideB),
                Track(number: 2, title: "Part IV: Psalm", durationSeconds: 422, side: .sideB)
            ],
            artworkStyle: .impulseStripes,
            paletteIndex: 3
        ),
        VinylRecord(
            id: selectedAmbientID,
            title: "Selected Ambient Works 85–92",
            artist: "Aphex Twin",
            year: 1992,
            label: "Apollo",
            genre: "Ambient Techno",
            crate: .ambientElectronic,
            pressingInfo: "2xLP Reissue",
            format: .lp2x,
            spinCount: 12,
            isFavorite: false,
            notes: "Cassette-hiss warmth translated beautifully to heavyweight 2xLP. \"Xtal\" and \"Heliosphan\" anchor late-night coding sessions.",
            tracks: [
                Track(number: 1, title: "Xtal", durationSeconds: 294, side: .sideA),
                Track(number: 2, title: "Tha", durationSeconds: 546, side: .sideA),
                Track(number: 3, title: "Pulsewidth", durationSeconds: 226, side: .sideA),
                Track(number: 4, title: "Ageispolis", durationSeconds: 323, side: .sideA),
                Track(number: 1, title: "Heliosphan", durationSeconds: 291, side: .sideB),
                Track(number: 2, title: "We Are the Music Makers", durationSeconds: 463, side: .sideB),
                Track(number: 3, title: "Schottkey 7th Path", durationSeconds: 308, side: .sideB),
                Track(number: 4, title: "Ptolemy", durationSeconds: 430, side: .sideB)
            ],
            artworkStyle: .acidGrid,
            paletteIndex: 4
        ),
        VinylRecord(
            id: rumoursID,
            title: "Rumours",
            artist: "Fleetwood Mac",
            year: 1977,
            label: "Warner Bros.",
            genre: "Classic Rock",
            crate: .indieClassics,
            pressingInfo: "45 RPM 2xLP",
            format: .lp2x,
            spinCount: 16,
            isFavorite: true,
            notes: "Kevin Gray and Steve Hoffman 45 RPM cut. Reference-grade drum weight on \"The Chain\" and acoustic intimacy on \"Never Going Back Again\".",
            tracks: [
                Track(number: 1, title: "Second Hand News", durationSeconds: 163, side: .sideA),
                Track(number: 2, title: "Dreams", durationSeconds: 254, side: .sideA),
                Track(number: 3, title: "Never Going Back Again", durationSeconds: 122, side: .sideA),
                Track(number: 4, title: "Don't Stop", durationSeconds: 191, side: .sideA),
                Track(number: 5, title: "Go Your Own Way", durationSeconds: 218, side: .sideA),
                Track(number: 6, title: "Songbird", durationSeconds: 200, side: .sideA),
                Track(number: 1, title: "The Chain", durationSeconds: 268, side: .sideB),
                Track(number: 2, title: "You Make Loving Fun", durationSeconds: 211, side: .sideB),
                Track(number: 3, title: "I Don't Want to Know", durationSeconds: 191, side: .sideB),
                Track(number: 4, title: "Oh Daddy", durationSeconds: 234, side: .sideB),
                Track(number: 5, title: "Gold Dust Woman", durationSeconds: 291, side: .sideB)
            ],
            artworkStyle: .classicCrest,
            paletteIndex: 5
        ),
        VinylRecord(
            id: chetBakerSingsID,
            title: "Chet Baker Sings",
            artist: "Chet Baker",
            year: 1954,
            label: "Pacific Jazz",
            genre: "Cool Jazz",
            crate: .lateNightJazz,
            pressingInfo: "Tone Poet 180g",
            format: .lp12,
            spinCount: 8,
            isFavorite: false,
            notes: "Tone Poet all-analog mono mastering puts Chet's vocal mic right between the speakers. Essential rainy-evening record.",
            tracks: [
                Track(number: 1, title: "That Old Feeling", durationSeconds: 183, side: .sideA),
                Track(number: 2, title: "It's Always You", durationSeconds: 215, side: .sideA),
                Track(number: 3, title: "Like Someone in Love", durationSeconds: 146, side: .sideA),
                Track(number: 4, title: "My Ideal", durationSeconds: 262, side: .sideA),
                Track(number: 5, title: "I've Never Been in Love Before", durationSeconds: 269, side: .sideA),
                Track(number: 6, title: "My Buddy", durationSeconds: 199, side: .sideA),
                Track(number: 1, title: "But Not for Me", durationSeconds: 184, side: .sideB),
                Track(number: 2, title: "Time After Time", durationSeconds: 166, side: .sideB),
                Track(number: 3, title: "I Get Along Without You Very Well", durationSeconds: 179, side: .sideB),
                Track(number: 4, title: "My Funny Valentine", durationSeconds: 139, side: .sideB),
                Track(number: 5, title: "There Will Never Be Another You", durationSeconds: 180, side: .sideB),
                Track(number: 6, title: "The Thrill Is Gone", durationSeconds: 171, side: .sideB)
            ],
            artworkStyle: .pacificPortrait,
            paletteIndex: 6
        ),
        VinylRecord(
            id: untrueID,
            title: "Untrue",
            artist: "Burial",
            year: 2007,
            label: "Hyperdub",
            genre: "UK Garage / Dubstep",
            crate: .ambientElectronic,
            pressingInfo: "2xLP Gatefold",
            format: .lp2x,
            spinCount: 7,
            isFavorite: false,
            notes: "2016 full-tracklist Hyperdub reissue with all beatless interludes restored. Vinyl crackle blends seamlessly into Burial's rain textures.",
            tracks: [
                Track(number: 1, title: "Archangel", durationSeconds: 238, side: .sideA),
                Track(number: 2, title: "Near Dark", durationSeconds: 234, side: .sideA),
                Track(number: 3, title: "Ghost Hardware", durationSeconds: 293, side: .sideA),
                Track(number: 4, title: "Endorphin", durationSeconds: 177, side: .sideA),
                Track(number: 1, title: "Etched Headplate", durationSeconds: 359, side: .sideB),
                Track(number: 2, title: "In McDonalds", durationSeconds: 127, side: .sideB),
                Track(number: 3, title: "Untrue", durationSeconds: 376, side: .sideB),
                Track(number: 4, title: "Shell of Light", durationSeconds: 280, side: .sideB),
                Track(number: 5, title: "Raver", durationSeconds: 299, side: .sideB)
            ],
            artworkStyle: .nocturneLines,
            paletteIndex: 7
        )
    ]

    static let initialQueue: [QueueEntry] = [
        QueueEntry(recordID: aLoveSupremeID),
        QueueEntry(recordID: musicForAirportsID)
    ]

    static func defaultTracks(for format: PressingFormat) -> [Track] {
        switch format {
        case .single7:
            return [
                Track(number: 1, title: "Side A Cut", durationSeconds: 214, side: .sideA),
                Track(number: 1, title: "Side B Cut", durationSeconds: 238, side: .sideB)
            ]
        case .lp12, .lp2x:
            return [
                Track(number: 1, title: "Opening Theme", durationSeconds: 285, side: .sideA),
                Track(number: 2, title: "Second Movement", durationSeconds: 312, side: .sideA),
                Track(number: 1, title: "Flip Side Prelude", durationSeconds: 264, side: .sideB),
                Track(number: 2, title: "Closing Reprise", durationSeconds: 340, side: .sideB)
            ]
        }
    }
}
