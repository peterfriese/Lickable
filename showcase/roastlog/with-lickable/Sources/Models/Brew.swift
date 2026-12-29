import Foundation

enum BrewMethod: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case v60 = "V60"
    case chemex = "Chemex"
    case aeroPress = "AeroPress"
    case espresso = "Espresso"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .v60:
            "drop"
        case .chemex:
            "hourglass"
        case .aeroPress:
            "arrow.down.to.line"
        case .espresso:
            "cup.and.saucer"
        }
    }

    var defaultDose: Double {
        switch self {
        case .v60: 18
        case .chemex: 30
        case .aeroPress: 16
        case .espresso: 18
        }
    }

    var defaultYield: Double {
        switch self {
        case .v60: 300
        case .chemex: 500
        case .aeroPress: 240
        case .espresso: 38
        }
    }

    var defaultTempCelsius: Int {
        switch self {
        case .v60: 93
        case .chemex: 94
        case .aeroPress: 90
        case .espresso: 93
        }
    }

    var defaultDurationSeconds: Int {
        switch self {
        case .v60: 180
        case .chemex: 255
        case .aeroPress: 120
        case .espresso: 29
        }
    }

    var defaultGrind: String {
        switch self {
        case .v60: "22"
        case .chemex: "28"
        case .aeroPress: "18"
        case .espresso: "7"
        }
    }
}

enum BrewMethodFilter: String, CaseIterable, Identifiable, Hashable, Sendable {
    case all = "All"
    case v60 = "V60"
    case chemex = "Chemex"
    case aeroPress = "AeroPress"
    case espresso = "Espresso"

    var id: String { rawValue }

    var method: BrewMethod? {
        switch self {
        case .all: nil
        case .v60: .v60
        case .chemex: .chemex
        case .aeroPress: .aeroPress
        case .espresso: .espresso
        }
    }
}

enum RoastLevel: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case light = "Light"
    case lightMedium = "Light-Medium"
    case medium = "Medium"
    case mediumDark = "Medium-Dark"
    case dark = "Dark"

    var id: String { rawValue }
}

struct Brew: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    var coffeeName: String
    var roaster: String
    var origin: String
    var roastLevel: RoastLevel
    var method: BrewMethod
    var doseGrams: Double
    var yieldGrams: Double
    var brewTimeSeconds: Int
    var waterTempCelsius: Int
    var grindSetting: String
    var rating: Int
    var tastingNotes: String
    var isFavorite: Bool
    var brewedAt: Date

    init(
        id: UUID = UUID(),
        coffeeName: String,
        roaster: String,
        origin: String,
        roastLevel: RoastLevel = .light,
        method: BrewMethod,
        doseGrams: Double,
        yieldGrams: Double,
        brewTimeSeconds: Int,
        waterTempCelsius: Int,
        grindSetting: String,
        rating: Int,
        tastingNotes: String,
        isFavorite: Bool = false,
        brewedAt: Date = .now
    ) {
        self.id = id
        self.coffeeName = coffeeName
        self.roaster = roaster
        self.origin = origin
        self.roastLevel = roastLevel
        self.method = method
        self.doseGrams = doseGrams
        self.yieldGrams = yieldGrams
        self.brewTimeSeconds = brewTimeSeconds
        self.waterTempCelsius = waterTempCelsius
        self.grindSetting = grindSetting
        self.rating = min(max(rating, 1), 5)
        self.tastingNotes = tastingNotes
        self.isFavorite = isFavorite
        self.brewedAt = brewedAt
    }

    var ratioValue: Double {
        guard doseGrams > 0 else { return 0 }
        return yieldGrams / doseGrams
    }

    var formattedDose: String {
        Self.formatGrams(doseGrams)
    }

    var formattedYield: String {
        Self.formatGrams(yieldGrams)
    }

    var formattedRatio: String {
        String(format: "1:%.1f", ratioValue)
    }

    var formattedDoseYieldRatio: String {
        "\(formattedDose) → \(formattedYield) · \(formattedRatio)"
    }

    var formattedBrewTime: String {
        Self.formatDuration(brewTimeSeconds)
    }

    var formattedWaterTemp: String {
        "\(waterTempCelsius)°C"
    }

    static func formatGrams(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(value))g"
        }
        return String(format: "%.1fg", value)
    }

    static func formatDuration(_ totalSeconds: Int) -> String {
        let clamped = max(0, totalSeconds)
        let minutes = clamped / 60
        let seconds = clamped % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    func matches(query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return coffeeName.localizedStandardContains(trimmed)
            || roaster.localizedStandardContains(trimmed)
            || tastingNotes.localizedStandardContains(trimmed)
            || origin.localizedStandardContains(trimmed)
    }
}

extension Brew {
    static let sampleBrews: [Brew] = {
        let now = Date.now
        let hour: TimeInterval = 3600
        return [
            Brew(
                id: UUID(uuidString: "A1000001-0000-4000-8000-000000000001")!,
                coffeeName: "Ethiopia Worka Sakaro",
                roaster: "La Cabra",
                origin: "Gedeb, Ethiopia",
                roastLevel: .light,
                method: .v60,
                doseGrams: 18,
                yieldGrams: 300,
                brewTimeSeconds: 175,
                waterTempCelsius: 93,
                grindSetting: "22",
                rating: 5,
                tastingNotes: "Bergamot, white peach, jasmine tea finish",
                isFavorite: true,
                brewedAt: now.addingTimeInterval(-2 * hour)
            ),
            Brew(
                id: UUID(uuidString: "A1000001-0000-4000-8000-000000000002")!,
                coffeeName: "Colombia Pink Bourbon",
                roaster: "Tim Wendelboe",
                origin: "Huila, Colombia",
                roastLevel: .light,
                method: .v60,
                doseGrams: 15,
                yieldGrams: 250,
                brewTimeSeconds: 160,
                waterTempCelsius: 94,
                grindSetting: "20",
                rating: 5,
                tastingNotes: "Red currant, blood orange, syrupy body",
                isFavorite: true,
                brewedAt: now.addingTimeInterval(-18 * hour)
            ),
            Brew(
                id: UUID(uuidString: "A1000001-0000-4000-8000-000000000003")!,
                coffeeName: "Kenya Nyeri Karindundu",
                roaster: "April Coffee",
                origin: "Nyeri, Kenya",
                roastLevel: .light,
                method: .chemex,
                doseGrams: 30,
                yieldGrams: 500,
                brewTimeSeconds: 255,
                waterTempCelsius: 94,
                grindSetting: "28",
                rating: 4,
                tastingNotes: "Blackberry jam, hibiscus, crisp acidity",
                isFavorite: false,
                brewedAt: now.addingTimeInterval(-42 * hour)
            ),
            Brew(
                id: UUID(uuidString: "A1000001-0000-4000-8000-000000000004")!,
                coffeeName: "Guatemala Huehuetenango",
                roaster: "Onyx Coffee Lab",
                origin: "Huehuetenango, Guatemala",
                roastLevel: .lightMedium,
                method: .aeroPress,
                doseGrams: 16,
                yieldGrams: 240,
                brewTimeSeconds: 125,
                waterTempCelsius: 90,
                grindSetting: "18",
                rating: 4,
                tastingNotes: "Milk chocolate, toasted hazelnut, caramel",
                isFavorite: false,
                brewedAt: now.addingTimeInterval(-66 * hour)
            ),
            Brew(
                id: UUID(uuidString: "A1000001-0000-4000-8000-000000000005")!,
                coffeeName: "Costa Rica Las Lajas",
                roaster: "Sey Coffee",
                origin: "Central Valley, Costa Rica",
                roastLevel: .light,
                method: .v60,
                doseGrams: 18,
                yieldGrams: 290,
                brewTimeSeconds: 185,
                waterTempCelsius: 92,
                grindSetting: "21",
                rating: 4,
                tastingNotes: "Honeyed apricot, mandarin zest, clean cup",
                isFavorite: false,
                brewedAt: now.addingTimeInterval(-90 * hour)
            ),
            Brew(
                id: UUID(uuidString: "A1000001-0000-4000-8000-000000000006")!,
                coffeeName: "Brazil Fazenda Rainha",
                roaster: "Five Elephant",
                origin: "Mogiana, Brazil",
                roastLevel: .medium,
                method: .espresso,
                doseGrams: 18,
                yieldGrams: 38,
                brewTimeSeconds: 29,
                waterTempCelsius: 93,
                grindSetting: "7",
                rating: 5,
                tastingNotes: "Dark cocoa nibs, roasted almond, velvety crema",
                isFavorite: true,
                brewedAt: now.addingTimeInterval(-120 * hour)
            )
        ]
    }()
}
