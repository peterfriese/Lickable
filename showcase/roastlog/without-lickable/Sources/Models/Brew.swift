import Foundation

enum BrewMethod: String, CaseIterable, Codable, Identifiable, Sendable {
    case v60 = "V60"
    case chemex = "Chemex"
    case aeroPress = "AeroPress"
    case espresso = "Espresso"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .v60: return "cone.fill"
        case .chemex: return "hourglass"
        case .aeroPress: return "cylinder.split.1x2.fill"
        case .espresso: return "cup.and.saucer.fill"
        }
    }

    var defaultDoseGrams: Double {
        switch self {
        case .v60: return 18
        case .chemex: return 30
        case .aeroPress: return 16
        case .espresso: return 18
        }
    }

    var defaultYieldGrams: Double {
        switch self {
        case .v60: return 300
        case .chemex: return 500
        case .aeroPress: return 240
        case .espresso: return 38
        }
    }

    var defaultTempCelsius: Int {
        switch self {
        case .v60: return 93
        case .chemex: return 94
        case .aeroPress: return 90
        case .espresso: return 93
        }
    }

    var defaultGrindSetting: String {
        switch self {
        case .v60: return "22"
        case .chemex: return "28"
        case .aeroPress: return "18"
        case .espresso: return "7"
        }
    }

    var defaultDurationSeconds: Int {
        switch self {
        case .v60: return 180
        case .chemex: return 255
        case .aeroPress: return 125
        case .espresso: return 29
        }
    }
}

enum RoastLevel: String, CaseIterable, Codable, Identifiable, Sendable {
    case light = "Light"
    case mediumLight = "Medium-Light"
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

    var formattedRatio: String {
        BrewFormatting.ratio(dose: doseGrams, yield: yieldGrams)
    }

    var formattedDoseYield: String {
        "\(BrewFormatting.grams(doseGrams)) → \(BrewFormatting.grams(yieldGrams))"
    }

    var formattedDoseYieldRatio: String {
        "\(formattedDoseYield) · \(formattedRatio)"
    }

    var formattedTime: String {
        BrewFormatting.duration(brewTimeSeconds)
    }

    func toTimerRecipe() -> TimerRecipe {
        let total = max(brewTimeSeconds, 25)
        let targetYield = max(Int(yieldGrams.rounded()), 20)

        let stages: [TimerStage]
        switch method {
        case .v60, .chemex:
            let bloomEnd = min(45, max(25, Int(Double(total) * 0.25)))
            let firstPourEnd = max(bloomEnd + 20, Int(Double(total) * 0.58))
            let finalEnd = max(firstPourEnd + 20, total)

            let bloomWeight = min(targetYield, max(Int((doseGrams * 2.5).rounded()), Int(Double(targetYield) * 0.15)))
            let firstPourWeight = min(targetYield, max(bloomWeight + 20, Int(Double(targetYield) * 0.57)))

            stages = [
                TimerStage(
                    name: "Bloom",
                    instruction: "Pour \(bloomWeight)g evenly over the coffee bed and gently swirl to saturate.",
                    startSeconds: 0,
                    endSeconds: bloomEnd,
                    targetWeightGrams: bloomWeight
                ),
                TimerStage(
                    name: "First Pour",
                    instruction: "Pour steadily in slow concentric circles up to \(firstPourWeight)g.",
                    startSeconds: bloomEnd,
                    endSeconds: firstPourEnd,
                    targetWeightGrams: firstPourWeight
                ),
                TimerStage(
                    name: "Final Pour & Drawdown",
                    instruction: "Complete the pour to \(targetYield)g, give a gentle swirl, and let draw down flat.",
                    startSeconds: firstPourEnd,
                    endSeconds: finalEnd,
                    targetWeightGrams: targetYield
                )
            ]

        case .aeroPress:
            let pourEnd = min(30, max(15, Int(Double(total) * 0.24)))
            let steepEnd = max(pourEnd + 25, Int(Double(total) * 0.72))
            let finalEnd = max(steepEnd + 20, total)

            stages = [
                TimerStage(
                    name: "Pour & Stir",
                    instruction: "Pour all \(targetYield)g of \(waterTempCelsius)°C water and stir gently 3 times.",
                    startSeconds: 0,
                    endSeconds: pourEnd,
                    targetWeightGrams: targetYield
                ),
                TimerStage(
                    name: "Steep",
                    instruction: "Insert the plunger slightly to create a vacuum seal and steep undisturbed.",
                    startSeconds: pourEnd,
                    endSeconds: steepEnd,
                    targetWeightGrams: targetYield
                ),
                TimerStage(
                    name: "Swirl & Plunge",
                    instruction: "Swirl gently and press smoothly until you hear a soft hiss.",
                    startSeconds: steepEnd,
                    endSeconds: finalEnd,
                    targetWeightGrams: targetYield
                )
            ]

        case .espresso:
            let preInfusionEnd = min(8, max(5, Int(Double(total) * 0.25)))
            let finalEnd = max(preInfusionEnd + 10, total)
            let preInfusionWeight = max(2, Int(Double(targetYield) * 0.1))

            stages = [
                TimerStage(
                    name: "Pre-Infusion",
                    instruction: "Saturate the puck evenly and watch for the first dark drops.",
                    startSeconds: 0,
                    endSeconds: preInfusionEnd,
                    targetWeightGrams: preInfusionWeight
                ),
                TimerStage(
                    name: "Extraction",
                    instruction: "Pull a steady honey-like stream to \(targetYield)g total yield.",
                    startSeconds: preInfusionEnd,
                    endSeconds: finalEnd,
                    targetWeightGrams: targetYield
                )
            ]
        }

        return TimerRecipe(
            id: "brew-\(id.uuidString)",
            name: coffeeName,
            subtitle: "\(roaster) · \(method.rawValue)",
            method: method,
            doseGrams: doseGrams,
            yieldGrams: yieldGrams,
            waterTempCelsius: waterTempCelsius,
            grindSetting: grindSetting,
            stages: stages,
            isCustomFromJournal: true
        )
    }
}

extension Brew {
    static var sampleBrews: [Brew] {
        let now = Date()
        let hour: TimeInterval = 3600
        let day: TimeInterval = 86400

        return [
            Brew(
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
                brewedAt: now.addingTimeInterval(-3 * hour)
            ),
            Brew(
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
                brewedAt: now.addingTimeInterval(-1 * day - 2 * hour)
            ),
            Brew(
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
                brewedAt: now.addingTimeInterval(-2 * day - 5 * hour)
            ),
            Brew(
                coffeeName: "Guatemala Huehuetenango",
                roaster: "Onyx Coffee Lab",
                origin: "Huehuetenango, Guatemala",
                roastLevel: .mediumLight,
                method: .aeroPress,
                doseGrams: 16,
                yieldGrams: 240,
                brewTimeSeconds: 125,
                waterTempCelsius: 90,
                grindSetting: "18",
                rating: 4,
                tastingNotes: "Milk chocolate, toasted hazelnut, caramel",
                isFavorite: false,
                brewedAt: now.addingTimeInterval(-3 * day - 4 * hour)
            ),
            Brew(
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
                brewedAt: now.addingTimeInterval(-5 * day)
            ),
            Brew(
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
                brewedAt: now.addingTimeInterval(-6 * day - 3 * hour)
            )
        ]
    }
}
