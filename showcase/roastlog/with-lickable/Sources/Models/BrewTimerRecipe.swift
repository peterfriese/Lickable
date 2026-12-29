import SwiftUI

enum BrewStageAccent: String, Hashable, Sendable {
    case bloom
    case firstPour
    case finalPour

    var color: Color {
        switch self {
        case .bloom:
            Color("BloomTint")
        case .firstPour:
            Color.accentColor
        case .finalPour:
            Color("RoastGold")
        }
    }
}

struct BrewStage: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let instruction: String
    let startSecond: Int
    let endSecond: Int
    let targetCumulativeGrams: Int
    let accent: BrewStageAccent

    var durationSeconds: Int {
        max(1, endSecond - startSecond)
    }

    var formattedWindow: String {
        "\(Brew.formatDuration(startSecond))–\(Brew.formatDuration(endSecond))"
    }
}

enum BrewPreset: String, CaseIterable, Identifiable, Hashable, Sendable {
    case v60Classic = "V60 Classic"
    case chemexTwoCup = "Chemex 2-Cup"
    case aeroPressStandard = "AeroPress Standard"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .v60Classic: "V60"
        case .chemexTwoCup: "Chemex"
        case .aeroPressStandard: "AeroPress"
        }
    }

    var recipe: BrewTimerRecipe {
        switch self {
        case .v60Classic:
            BrewTimerRecipe(
                id: "preset-v60-classic",
                title: "V60 Classic",
                subtitle: "Balanced 3-stage pour-over",
                method: .v60,
                doseGrams: 18,
                yieldGrams: 300,
                waterTempCelsius: 93,
                preset: .v60Classic,
                stages: [
                    BrewStage(
                        id: "v60-bloom",
                        name: "Bloom",
                        instruction: "Pour evenly to saturate grounds, then give a gentle swirl.",
                        startSecond: 0,
                        endSecond: 45,
                        targetCumulativeGrams: 45,
                        accent: .bloom
                    ),
                    BrewStage(
                        id: "v60-first-pour",
                        name: "First Pour",
                        instruction: "Pour in slow concentric circles from the center outward.",
                        startSecond: 45,
                        endSecond: 105,
                        targetCumulativeGrams: 170,
                        accent: .firstPour
                    ),
                    BrewStage(
                        id: "v60-final-pour",
                        name: "Final Pour & Drawdown",
                        instruction: "Top up to target weight, swirl once to level the bed, and let drain.",
                        startSecond: 105,
                        endSecond: 180,
                        targetCumulativeGrams: 300,
                        accent: .finalPour
                    )
                ]
            )
        case .chemexTwoCup:
            BrewTimerRecipe(
                id: "preset-chemex-2cup",
                title: "Chemex 2-Cup",
                subtitle: "Crisp, tea-like filter brew",
                method: .chemex,
                doseGrams: 30,
                yieldGrams: 500,
                waterTempCelsius: 94,
                preset: .chemexTwoCup,
                stages: [
                    BrewStage(
                        id: "chemex-bloom",
                        name: "Bloom",
                        instruction: "Wet all grounds evenly and allow CO2 to degas.",
                        startSecond: 0,
                        endSecond: 45,
                        targetCumulativeGrams: 60,
                        accent: .bloom
                    ),
                    BrewStage(
                        id: "chemex-first-pour",
                        name: "First Pour",
                        instruction: "Maintain a steady spiral pour keeping water level below the rim.",
                        startSecond: 45,
                        endSecond: 135,
                        targetCumulativeGrams: 300,
                        accent: .firstPour
                    ),
                    BrewStage(
                        id: "chemex-final-pour",
                        name: "Final Pour & Drawdown",
                        instruction: "Finish pouring to 500g and allow a clean, steady drawdown.",
                        startSecond: 135,
                        endSecond: 255,
                        targetCumulativeGrams: 500,
                        accent: .finalPour
                    )
                ]
            )
        case .aeroPressStandard:
            BrewTimerRecipe(
                id: "preset-aeropress-standard",
                title: "AeroPress Standard",
                subtitle: "Sweet, full-bodied immersion",
                method: .aeroPress,
                doseGrams: 16,
                yieldGrams: 240,
                waterTempCelsius: 90,
                preset: .aeroPressStandard,
                stages: [
                    BrewStage(
                        id: "aeropress-bloom",
                        name: "Bloom & Stir",
                        instruction: "Add initial water and stir gently back and forth three times.",
                        startSecond: 0,
                        endSecond: 30,
                        targetCumulativeGrams: 60,
                        accent: .bloom
                    ),
                    BrewStage(
                        id: "aeropress-steep",
                        name: "Pour & Steep",
                        instruction: "Fill to target weight and insert plunger slightly to hold vacuum.",
                        startSecond: 30,
                        endSecond: 90,
                        targetCumulativeGrams: 240,
                        accent: .firstPour
                    ),
                    BrewStage(
                        id: "aeropress-press",
                        name: "Gentle Press",
                        instruction: "Apply steady, gentle downward pressure until you hear a soft hiss.",
                        startSecond: 90,
                        endSecond: 120,
                        targetCumulativeGrams: 240,
                        accent: .finalPour
                    )
                ]
            )
        }
    }
}

struct BrewTimerRecipe: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitle: String?
    let method: BrewMethod
    let doseGrams: Double
    let yieldGrams: Double
    let waterTempCelsius: Int
    let preset: BrewPreset?
    let stages: [BrewStage]

    var totalDurationSeconds: Int {
        stages.last?.endSecond ?? 180
    }

    var formattedRatio: String {
        guard doseGrams > 0 else { return "1:0.0" }
        return String(format: "1:%.1f", yieldGrams / doseGrams)
    }

    var formattedParameters: String {
        "\(Brew.formatGrams(doseGrams)) → \(Brew.formatGrams(yieldGrams)) · \(formattedRatio) · \(waterTempCelsius)°C"
    }

    static func from(brew: Brew) -> BrewTimerRecipe {
        let total = max(25, brew.brewTimeSeconds)
        let targetYield = max(20, Int(brew.yieldGrams.rounded()))

        switch brew.method {
        case .espresso:
            let preInfusionEnd = max(5, Int((Double(total) * 0.25).rounded()))
            let rampEnd = max(preInfusionEnd + 5, Int((Double(total) * 0.65).rounded()))
            let preYield = max(4, Int((Double(targetYield) * 0.15).rounded()))
            let midYield = max(preYield + 6, Int((Double(targetYield) * 0.60).rounded()))
            return BrewTimerRecipe(
                id: "brew-\(brew.id.uuidString)",
                title: brew.coffeeName,
                subtitle: "\(brew.roaster) · \(brew.method.rawValue)",
                method: brew.method,
                doseGrams: brew.doseGrams,
                yieldGrams: brew.yieldGrams,
                waterTempCelsius: brew.waterTempCelsius,
                preset: nil,
                stages: [
                    BrewStage(
                        id: "esp-preinfusion",
                        name: "Pre-Infusion",
                        instruction: "Saturate the puck evenly and watch for first espresso drops.",
                        startSecond: 0,
                        endSecond: preInfusionEnd,
                        targetCumulativeGrams: preYield,
                        accent: .bloom
                    ),
                    BrewStage(
                        id: "esp-extraction",
                        name: "Heart of Shot",
                        instruction: "Hold steady 9-bar flow with a warm tiger-striped stream.",
                        startSecond: preInfusionEnd,
                        endSecond: rampEnd,
                        targetCumulativeGrams: midYield,
                        accent: .firstPour
                    ),
                    BrewStage(
                        id: "esp-finish",
                        name: "Finish & Cut",
                        instruction: "Stop the pump just before target yield to capture syrupy sweetness.",
                        startSecond: rampEnd,
                        endSecond: total,
                        targetCumulativeGrams: targetYield,
                        accent: .finalPour
                    )
                ]
            )
        case .aeroPress:
            let bloomEnd = max(20, Int((Double(total) * 0.25).rounded()))
            let steepEnd = max(bloomEnd + 25, Int((Double(total) * 0.72).rounded()))
            let bloomWater = min(targetYield, max(30, Int((brew.doseGrams * 3.0).rounded())))
            return BrewTimerRecipe(
                id: "brew-\(brew.id.uuidString)",
                title: brew.coffeeName,
                subtitle: "\(brew.roaster) · \(brew.method.rawValue)",
                method: brew.method,
                doseGrams: brew.doseGrams,
                yieldGrams: brew.yieldGrams,
                waterTempCelsius: brew.waterTempCelsius,
                preset: nil,
                stages: [
                    BrewStage(
                        id: "ap-bloom",
                        name: "Bloom & Stir",
                        instruction: "Saturate grounds evenly and stir gently to remove dry clumps.",
                        startSecond: 0,
                        endSecond: bloomEnd,
                        targetCumulativeGrams: bloomWater,
                        accent: .bloom
                    ),
                    BrewStage(
                        id: "ap-steep",
                        name: "Pour & Steep",
                        instruction: "Top up to target water weight and let steep undisturbed.",
                        startSecond: bloomEnd,
                        endSecond: steepEnd,
                        targetCumulativeGrams: targetYield,
                        accent: .firstPour
                    ),
                    BrewStage(
                        id: "ap-press",
                        name: "Gentle Press",
                        instruction: "Press smoothly over the final seconds for a clean cup.",
                        startSecond: steepEnd,
                        endSecond: total,
                        targetCumulativeGrams: targetYield,
                        accent: .finalPour
                    )
                ]
            )
        case .v60, .chemex:
            let bloomEnd = min(50, max(30, Int((Double(total) * 0.25).rounded())))
            let firstPourEnd = max(bloomEnd + 30, Int((Double(total) * 0.58).rounded()))
            let bloomWater = min(targetYield, max(30, Int((brew.doseGrams * 2.5).rounded())))
            let firstPourWater = min(targetYield, max(bloomWater + 30, Int((Double(targetYield) * 0.57).rounded())))
            return BrewTimerRecipe(
                id: "brew-\(brew.id.uuidString)",
                title: brew.coffeeName,
                subtitle: "\(brew.roaster) · \(brew.method.rawValue)",
                method: brew.method,
                doseGrams: brew.doseGrams,
                yieldGrams: brew.yieldGrams,
                waterTempCelsius: brew.waterTempCelsius,
                preset: nil,
                stages: [
                    BrewStage(
                        id: "po-bloom",
                        name: "Bloom",
                        instruction: "Saturate grounds evenly and swirl gently to settle the bed.",
                        startSecond: 0,
                        endSecond: bloomEnd,
                        targetCumulativeGrams: bloomWater,
                        accent: .bloom
                    ),
                    BrewStage(
                        id: "po-first",
                        name: "First Pour",
                        instruction: "Pour steadily in concentric circles keeping turbulence gentle.",
                        startSecond: bloomEnd,
                        endSecond: firstPourEnd,
                        targetCumulativeGrams: firstPourWater,
                        accent: .firstPour
                    ),
                    BrewStage(
                        id: "po-final",
                        name: "Final Pour & Drawdown",
                        instruction: "Reach target yield, give one final swirl, and let water draw down.",
                        startSecond: firstPourEnd,
                        endSecond: total,
                        targetCumulativeGrams: targetYield,
                        accent: .finalPour
                    )
                ]
            )
        }
    }
}
