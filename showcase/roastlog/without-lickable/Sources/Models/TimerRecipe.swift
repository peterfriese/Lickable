import Foundation

struct TimerStage: Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String
    let instruction: String
    let startSeconds: Int
    let endSeconds: Int
    let targetWeightGrams: Int

    init(
        id: UUID = UUID(),
        name: String,
        instruction: String,
        startSeconds: Int,
        endSeconds: Int,
        targetWeightGrams: Int
    ) {
        self.id = id
        self.name = name
        self.instruction = instruction
        self.startSeconds = startSeconds
        self.endSeconds = endSeconds
        self.targetWeightGrams = targetWeightGrams
    }

    var durationSeconds: Int {
        max(1, endSeconds - startSeconds)
    }

    var timeRangeFormatted: String {
        "\(BrewFormatting.duration(startSeconds))–\(BrewFormatting.duration(endSeconds))"
    }
}

struct TimerRecipe: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let subtitle: String
    let method: BrewMethod
    let doseGrams: Double
    let yieldGrams: Double
    let waterTempCelsius: Int
    let grindSetting: String
    let stages: [TimerStage]
    let isCustomFromJournal: Bool

    init(
        id: String,
        name: String,
        subtitle: String,
        method: BrewMethod,
        doseGrams: Double,
        yieldGrams: Double,
        waterTempCelsius: Int,
        grindSetting: String,
        stages: [TimerStage],
        isCustomFromJournal: Bool = false
    ) {
        self.id = id
        self.name = name
        self.subtitle = subtitle
        self.method = method
        self.doseGrams = doseGrams
        self.yieldGrams = yieldGrams
        self.waterTempCelsius = waterTempCelsius
        self.grindSetting = grindSetting
        self.stages = stages
        self.isCustomFromJournal = isCustomFromJournal
    }

    var totalDurationSeconds: Int {
        stages.last?.endSeconds ?? 0
    }

    var formattedRatio: String {
        BrewFormatting.ratio(dose: doseGrams, yield: yieldGrams)
    }

    var formattedSummary: String {
        "\(BrewFormatting.grams(doseGrams)) → \(BrewFormatting.grams(yieldGrams)) · \(formattedRatio) · \(waterTempCelsius)°C"
    }
}

extension TimerRecipe {
    static let v60Classic = TimerRecipe(
        id: "preset-v60-classic",
        name: "V60 Classic",
        subtitle: "Balanced 3-stage pour-over",
        method: .v60,
        doseGrams: 18,
        yieldGrams: 300,
        waterTempCelsius: 93,
        grindSetting: "22",
        stages: [
            TimerStage(
                name: "Bloom",
                instruction: "Saturate all grounds gently with 45g water and swirl once.",
                startSeconds: 0,
                endSeconds: 45,
                targetWeightGrams: 45
            ),
            TimerStage(
                name: "First Pour",
                instruction: "Pour slowly in concentric circles from center outward to 170g.",
                startSeconds: 45,
                endSeconds: 105,
                targetWeightGrams: 170
            ),
            TimerStage(
                name: "Final Pour & Drawdown",
                instruction: "Top up gently to 300g, give one swirl, and let draw down flat.",
                startSeconds: 105,
                endSeconds: 180,
                targetWeightGrams: 300
            )
        ]
    )

    static let chemexTwoCup = TimerRecipe(
        id: "preset-chemex-2cup",
        name: "Chemex 2-Cup",
        subtitle: "Clean, tea-like carafe brew",
        method: .chemex,
        doseGrams: 30,
        yieldGrams: 500,
        waterTempCelsius: 94,
        grindSetting: "28",
        stages: [
            TimerStage(
                name: "Bloom",
                instruction: "Wet the medium-coarse bed evenly with 60g of water and let degas.",
                startSeconds: 0,
                endSeconds: 45,
                targetWeightGrams: 60
            ),
            TimerStage(
                name: "First Pour",
                instruction: "Pour in steady spirals to 280g while keeping the slurry level even.",
                startSeconds: 45,
                endSeconds: 120,
                targetWeightGrams: 280
            ),
            TimerStage(
                name: "Final Pour & Drawdown",
                instruction: "Finish pouring to 500g by 3:00 and allow a crisp drawdown.",
                startSeconds: 120,
                endSeconds: 255,
                targetWeightGrams: 500
            )
        ]
    )

    static let aeroPressStandard = TimerRecipe(
        id: "preset-aeropress-standard",
        name: "AeroPress Standard",
        subtitle: "Sweet, full-bodied single cup",
        method: .aeroPress,
        doseGrams: 16,
        yieldGrams: 240,
        waterTempCelsius: 90,
        grindSetting: "18",
        stages: [
            TimerStage(
                name: "Pour & Stir",
                instruction: "Add 240g water at 90°C and stir gently three times back and forth.",
                startSeconds: 0,
                endSeconds: 30,
                targetWeightGrams: 240
            ),
            TimerStage(
                name: "Steep",
                instruction: "Insert the plunger 1cm to seal and let steep undisturbed.",
                startSeconds: 30,
                endSeconds: 90,
                targetWeightGrams: 240
            ),
            TimerStage(
                name: "Swirl & Plunge",
                instruction: "Give a gentle swirl and press smoothly over 35 seconds.",
                startSeconds: 90,
                endSeconds: 125,
                targetWeightGrams: 240
            )
        ]
    )

    static let presets: [TimerRecipe] = [
        .v60Classic,
        .chemexTwoCup,
        .aeroPressStandard
    ]
}
