import Foundation

enum SampleRecords {
    static let kindOfBlueID = UUID(uuidString: "11111111-1111-4111-8111-111111111101")!
    static let musicForAirportsID = UUID(uuidString: "11111111-1111-4111-8111-111111111102")!
    static let inRainbowsID = UUID(uuidString: "11111111-1111-4111-8111-111111111103")!
    static let aLoveSupremeID = UUID(uuidString: "11111111-1111-4111-8111-111111111104")!
    static let saw8592ID = UUID(uuidString: "11111111-1111-4111-8111-111111111105")!
    static let rumoursID = UUID(uuidString: "11111111-1111-4111-8111-111111111106")!
    static let chetBakerSingsID = UUID(uuidString: "11111111-1111-4111-8111-111111111107")!
    static let untrueID = UUID(uuidString: "11111111-1111-4111-8111-111111111108")!

    static var initialCatalog: [VinylRecord] {
        let baseDate = Date(timeIntervalSince1970: 1_760_000_000)

        return [
            VinylRecord(
                id: kindOfBlueID,
                title: "Kind of Blue",
                artist: "Miles Davis",
                year: 1959,
                label: "Columbia",
                genre: "Modal Jazz",
                crate: .lateNightJazz,
                format: .lp12,
                pressingInfo: "180g Mono Reissue",
                spinCount: 14,
                isFavorite: true,
                notes: "Dead-quiet mono pressing. Bill Evans's opening voicings on Blue in Green sound like the piano is sitting three feet left of the speakers.",
                tracks: [
                    Track(side: .a, number: 1, title: "So What", durationSeconds: 562),
                    Track(side: .a, number: 2, title: "Freddie Freeloader", durationSeconds: 586),
                    Track(side: .a, number: 3, title: "Blue in Green", durationSeconds: 337),
                    Track(side: .b, number: 1, title: "All Blues", durationSeconds: 693),
                    Track(side: .b, number: 2, title: "Flamenco Sketches", durationSeconds: 566)
                ],
                artwork: ArtworkSpec(
                    motif: .blueNoteSplit,
                    backgroundHex: "#0D1E33",
                    primaryHex: "#2464A6",
                    secondaryHex: "#7FB3E3",
                    inkHex: "#F4EFE6",
                    catalogCode: "CL 1355"
                ),
                dateAdded: baseDate.addingTimeInterval(-86_400 * 30)
            ),

            VinylRecord(
                id: musicForAirportsID,
                title: "Music for Airports",
                artist: "Brian Eno",
                year: 1978,
                label: "Polydor",
                genre: "Ambient",
                crate: .ambientElectronic,
                format: .lp12,
                pressingInfo: "UK Original Press",
                spinCount: 11,
                isFavorite: true,
                notes: "Early Sunday morning staple. Slight sleeve wear along the spine, but the tape loops on 1/1 float effortlessly through the room.",
                tracks: [
                    Track(side: .a, number: 1, title: "1/1", durationSeconds: 1040),
                    Track(side: .a, number: 2, title: "2/1", durationSeconds: 534),
                    Track(side: .b, number: 1, title: "1/2", durationSeconds: 734),
                    Track(side: .b, number: 2, title: "2/2", durationSeconds: 578)
                ],
                artwork: ArtworkSpec(
                    motif: .airportGrid,
                    backgroundHex: "#EBE7DE",
                    primaryHex: "#315D82",
                    secondaryHex: "#8DA7BA",
                    inkHex: "#1C232B",
                    catalogCode: "AMB 001"
                ),
                dateAdded: baseDate.addingTimeInterval(-86_400 * 26)
            ),

            VinylRecord(
                id: inRainbowsID,
                title: "In Rainbows",
                artist: "Radiohead",
                year: 2007,
                label: "XL Recordings",
                genre: "Art Rock",
                crate: .indieClassics,
                format: .lp12,
                pressingInfo: "180g Gatefold",
                spinCount: 19,
                isFavorite: true,
                notes: "Rich low end on All I Need and crystalline percussion on Reckoner. Easily the most played sleeve in the front crate.",
                tracks: [
                    Track(side: .a, number: 1, title: "15 Step", durationSeconds: 237),
                    Track(side: .a, number: 2, title: "Bodysnatchers", durationSeconds: 242),
                    Track(side: .a, number: 3, title: "Nude", durationSeconds: 255),
                    Track(side: .a, number: 4, title: "Weird Fishes / Arpeggi", durationSeconds: 318),
                    Track(side: .a, number: 5, title: "All I Need", durationSeconds: 228),
                    Track(side: .b, number: 1, title: "Faust Arp", durationSeconds: 129),
                    Track(side: .b, number: 2, title: "Reckoner", durationSeconds: 290),
                    Track(side: .b, number: 3, title: "House of Cards", durationSeconds: 328),
                    Track(side: .b, number: 4, title: "Jigsaw Falling into Place", durationSeconds: 249),
                    Track(side: .b, number: 5, title: "Videotape", durationSeconds: 279)
                ],
                artwork: ArtworkSpec(
                    motif: .spectrumBands,
                    backgroundHex: "#141215",
                    primaryHex: "#E3522D",
                    secondaryHex: "#F1B731",
                    inkHex: "#F9F5ED",
                    catalogCode: "XLLP 324"
                ),
                dateAdded: baseDate.addingTimeInterval(-86_400 * 22)
            ),

            VinylRecord(
                id: aLoveSupremeID,
                title: "A Love Supreme",
                artist: "John Coltrane",
                year: 1965,
                label: "Impulse!",
                genre: "Spiritual Jazz",
                crate: .lateNightJazz,
                format: .lp12,
                pressingInfo: "Acoustic Sounds 180g",
                spinCount: 9,
                isFavorite: false,
                notes: "Heavy Stoughton tip-on gatefold. Elvin Jones's cymbals on Part III Pursuance hit with startling room presence.",
                tracks: [
                    Track(side: .a, number: 1, title: "Part I: Acknowledgement", durationSeconds: 463),
                    Track(side: .a, number: 2, title: "Part II: Resolution", durationSeconds: 440),
                    Track(side: .b, number: 1, title: "Part III: Pursuance", durationSeconds: 642),
                    Track(side: .b, number: 2, title: "Part IV: Psalm", durationSeconds: 425)
                ],
                artwork: ArtworkSpec(
                    motif: .monolithArcs,
                    backgroundHex: "#181411",
                    primaryHex: "#D85C22",
                    secondaryHex: "#E7A548",
                    inkHex: "#F6EFE2",
                    catalogCode: "A-77"
                ),
                dateAdded: baseDate.addingTimeInterval(-86_400 * 18)
            ),

            VinylRecord(
                id: saw8592ID,
                title: "Selected Ambient Works 85–92",
                artist: "Aphex Twin",
                year: 1992,
                label: "Apollo",
                genre: "Ambient Techno",
                crate: .ambientElectronic,
                format: .doubleLP,
                pressingInfo: "2xLP Reissue",
                spinCount: 12,
                isFavorite: false,
                notes: "Warm cassette-hiss texture translates beautifully to wax. Xtal into Tha is still unbeatable late-night coding music.",
                tracks: [
                    Track(side: .a, number: 1, title: "Xtal", durationSeconds: 294),
                    Track(side: .a, number: 2, title: "Tha", durationSeconds: 546),
                    Track(side: .a, number: 3, title: "Pulsewidth", durationSeconds: 226),
                    Track(side: .a, number: 4, title: "Ageispolis", durationSeconds: 323),
                    Track(side: .a, number: 5, title: "i", durationSeconds: 77),
                    Track(side: .a, number: 6, title: "Green Calx", durationSeconds: 365),
                    Track(side: .b, number: 1, title: "Heliosphan", durationSeconds: 291),
                    Track(side: .b, number: 2, title: "We Are the Music Makers", durationSeconds: 463),
                    Track(side: .b, number: 3, title: "Schottkey 7th Path", durationSeconds: 308),
                    Track(side: .b, number: 4, title: "Ptolemy", durationSeconds: 430),
                    Track(side: .b, number: 5, title: "Hedphelym", durationSeconds: 360),
                    Track(side: .b, number: 6, title: "Delphium", durationSeconds: 326),
                    Track(side: .b, number: 7, title: "Actium", durationSeconds: 452)
                ],
                artwork: ArtworkSpec(
                    motif: .circuitGlyph,
                    backgroundHex: "#121817",
                    primaryHex: "#55C7A0",
                    secondaryHex: "#2B5B4E",
                    inkHex: "#EAF5F1",
                    catalogCode: "AMB 3922"
                ),
                dateAdded: baseDate.addingTimeInterval(-86_400 * 14)
            ),

            VinylRecord(
                id: rumoursID,
                title: "Rumours",
                artist: "Fleetwood Mac",
                year: 1977,
                label: "Warner Bros.",
                genre: "Classic Rock",
                crate: .indieClassics,
                format: .doubleLP,
                pressingInfo: "45 RPM 2xLP",
                spinCount: 16,
                isFavorite: true,
                notes: "Cut at 45 RPM by Kevin Gray and Steve Hoffman. The kick drum on Dreams and acoustic strings on Never Going Back Again are reference-grade.",
                tracks: [
                    Track(side: .a, number: 1, title: "Second Hand News", durationSeconds: 176),
                    Track(side: .a, number: 2, title: "Dreams", durationSeconds: 257),
                    Track(side: .a, number: 3, title: "Never Going Back Again", durationSeconds: 134),
                    Track(side: .a, number: 4, title: "Don't Stop", durationSeconds: 193),
                    Track(side: .a, number: 5, title: "Go Your Own Way", durationSeconds: 223),
                    Track(side: .a, number: 6, title: "Songbird", durationSeconds: 200),
                    Track(side: .b, number: 1, title: "The Chain", durationSeconds: 270),
                    Track(side: .b, number: 2, title: "You Make Loving Fun", durationSeconds: 211),
                    Track(side: .b, number: 3, title: "I Don't Want to Know", durationSeconds: 195),
                    Track(side: .b, number: 4, title: "Oh Daddy", durationSeconds: 236),
                    Track(side: .b, number: 5, title: "Gold Dust Woman", durationSeconds: 291)
                ],
                artwork: ArtworkSpec(
                    motif: .ivoryArch,
                    backgroundHex: "#EFE8DA",
                    primaryHex: "#2A2420",
                    secondaryHex: "#B98E52",
                    inkHex: "#1E1A17",
                    catalogCode: "BSK 3010"
                ),
                dateAdded: baseDate.addingTimeInterval(-86_400 * 10)
            ),

            VinylRecord(
                id: chetBakerSingsID,
                title: "Chet Baker Sings",
                artist: "Chet Baker",
                year: 1954,
                label: "Pacific Jazz",
                genre: "Cool Jazz",
                crate: .lateNightJazz,
                format: .lp12,
                pressingInfo: "Tone Poet 180g",
                spinCount: 8,
                isFavorite: false,
                notes: "Intimate vocal placement right down the center channel. Pour a glass of something dark and drop the needle on Side B.",
                tracks: [
                    Track(side: .a, number: 1, title: "That Old Feeling", durationSeconds: 183),
                    Track(side: .a, number: 2, title: "It's Always You", durationSeconds: 215),
                    Track(side: .a, number: 3, title: "Like Someone in Love", durationSeconds: 146),
                    Track(side: .a, number: 4, title: "My Ideal", durationSeconds: 262),
                    Track(side: .a, number: 5, title: "I've Never Been in Love Before", durationSeconds: 269),
                    Track(side: .a, number: 6, title: "My Buddy", durationSeconds: 199),
                    Track(side: .b, number: 1, title: "But Not for Me", durationSeconds: 184),
                    Track(side: .b, number: 2, title: "Time After Time", durationSeconds: 166),
                    Track(side: .b, number: 3, title: "I Get Along Without You Very Well", durationSeconds: 179),
                    Track(side: .b, number: 4, title: "My Funny Valentine", durationSeconds: 139),
                    Track(side: .b, number: 5, title: "There Will Never Be Another You", durationSeconds: 180),
                    Track(side: .b, number: 6, title: "The Thrill Is Gone", durationSeconds: 171)
                ],
                artwork: ArtworkSpec(
                    motif: .pacificWave,
                    backgroundHex: "#163142",
                    primaryHex: "#48A2C6",
                    secondaryHex: "#E7B451",
                    inkHex: "#F5F1E8",
                    catalogCode: "PJ-1222"
                ),
                dateAdded: baseDate.addingTimeInterval(-86_400 * 6)
            ),

            VinylRecord(
                id: untrueID,
                title: "Untrue",
                artist: "Burial",
                year: 2007,
                label: "Hyperdub",
                genre: "UK Garage",
                crate: .ambientElectronic,
                format: .doubleLP,
                pressingInfo: "2xLP Gatefold",
                spinCount: 7,
                isFavorite: false,
                notes: "Built-in vinyl crackle layered with real stylus warmth. Rainy night London energy from start to finish.",
                tracks: [
                    Track(side: .a, number: 1, title: "Archangel", durationSeconds: 238),
                    Track(side: .a, number: 2, title: "Near Dark", durationSeconds: 234),
                    Track(side: .a, number: 3, title: "Ghost Hardware", durationSeconds: 293),
                    Track(side: .a, number: 4, title: "Endorphin", durationSeconds: 177),
                    Track(side: .a, number: 5, title: "Etched Headplate", durationSeconds: 359),
                    Track(side: .a, number: 6, title: "In McDonalds", durationSeconds: 127),
                    Track(side: .b, number: 1, title: "Untrue", durationSeconds: 376),
                    Track(side: .b, number: 2, title: "Shell of Light", durationSeconds: 280),
                    Track(side: .b, number: 3, title: "Dog Shelter", durationSeconds: 179),
                    Track(side: .b, number: 4, title: "Homeless", durationSeconds: 320),
                    Track(side: .b, number: 5, title: "UK", durationSeconds: 100),
                    Track(side: .b, number: 6, title: "Raver", durationSeconds: 299)
                ],
                artwork: ArtworkSpec(
                    motif: .nocturneLines,
                    backgroundHex: "#0D1318",
                    primaryHex: "#4E8296",
                    secondaryHex: "#243946",
                    inkHex: "#DFE8EE",
                    catalogCode: "HDBLP002"
                ),
                dateAdded: baseDate.addingTimeInterval(-86_400 * 2)
            )
        ]
    }
}
