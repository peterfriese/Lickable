import Foundation
import Observation

@MainActor
@Observable
final class BrewTimerModel {
    private(set) var recipe: BrewTimerRecipe
    var selectedPreset: BrewPreset
    private(set) var elapsedSeconds: TimeInterval = 0
    private(set) var isRunning: Bool = false

    private(set) var stageTransitionCount: Int = 0
    private(set) var completionCount: Int = 0
    private(set) var controlTapCount: Int = 0

    @ObservationIgnored
    private var tickerTask: Task<Void, Never>?

    init(initialPreset: BrewPreset = .v60Classic) {
        self.selectedPreset = initialPreset
        self.recipe = initialPreset.recipe
    }

    var totalDuration: TimeInterval {
        TimeInterval(recipe.totalDurationSeconds)
    }

    var isCompleted: Bool {
        elapsedSeconds >= totalDuration
    }

    var overallProgress: Double {
        guard totalDuration > 0 else { return 0 }
        return min(max(elapsedSeconds / totalDuration, 0), 1)
    }

    var currentStageIndex: Int {
        guard !recipe.stages.isEmpty else { return 0 }
        if isCompleted {
            return recipe.stages.count - 1
        }
        for (index, stage) in recipe.stages.enumerated() {
            if elapsedSeconds < TimeInterval(stage.endSecond) {
                return index
            }
        }
        return recipe.stages.count - 1
    }

    var currentStage: BrewStage? {
        guard recipe.stages.indices.contains(currentStageIndex) else { return nil }
        return recipe.stages[currentStageIndex]
    }

    var stageProgress: Double {
        guard let stage = currentStage else { return 0 }
        if isCompleted { return 1 }
        let start = TimeInterval(stage.startSecond)
        let duration = TimeInterval(stage.durationSeconds)
        return min(max((elapsedSeconds - start) / duration, 0), 1)
    }

    var stageRemainingSeconds: Int {
        guard let stage = currentStage else { return 0 }
        if isCompleted { return 0 }
        return max(0, Int(ceil(TimeInterval(stage.endSecond) - elapsedSeconds)))
    }

    var elapsedWholeSeconds: Int {
        min(recipe.totalDurationSeconds, Int(floor(elapsedSeconds)))
    }

    var cumulativeTargetWaterGrams: Int {
        currentStage?.targetCumulativeGrams ?? Int(recipe.yieldGrams.rounded())
    }

    var canSkipStage: Bool {
        !isCompleted && !recipe.stages.isEmpty
    }

    var isUsingCustomBrewRecipe: Bool {
        recipe.preset == nil
    }

    func selectPreset(_ preset: BrewPreset) {
        stopTicker()
        selectedPreset = preset
        recipe = preset.recipe
        elapsedSeconds = 0
        controlTapCount += 1
    }

    func loadBrew(_ brew: Brew) {
        stopTicker()
        recipe = BrewTimerRecipe.from(brew: brew)
        switch brew.method {
        case .v60, .espresso:
            selectedPreset = .v60Classic
        case .chemex:
            selectedPreset = .chemexTwoCup
        case .aeroPress:
            selectedPreset = .aeroPressStandard
        }
        elapsedSeconds = 0
    }

    func toggleStartPause() {
        controlTapCount += 1
        if isRunning {
            stopTicker()
        } else {
            if isCompleted {
                elapsedSeconds = 0
            }
            startTicker()
        }
    }

    func reset() {
        stopTicker()
        elapsedSeconds = 0
        controlTapCount += 1
    }

    func skipToNextStage() {
        guard canSkipStage else { return }
        let nextIndex = currentStageIndex + 1
        if recipe.stages.indices.contains(nextIndex) {
            elapsedSeconds = TimeInterval(recipe.stages[nextIndex].startSecond)
            stageTransitionCount += 1
        } else {
            elapsedSeconds = totalDuration
            stopTicker()
            completionCount += 1
        }
    }

    func stageStatus(for stage: BrewStage) -> StageCompletionState {
        if isCompleted || elapsedSeconds >= TimeInterval(stage.endSecond) {
            return .completed
        }
        if let active = currentStage, active.id == stage.id {
            return .active
        }
        return .upcoming
    }

    private func startTicker() {
        isRunning = true
        let tickInterval: TimeInterval = 0.1
        tickerTask?.cancel()
        tickerTask = Task { [weak self] in
            var lastTick = Date.now
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled, let self, self.isRunning else { break }
                let now = Date.now
                let delta = min(max(now.timeIntervalSince(lastTick), tickInterval * 0.5), 0.5)
                lastTick = now
                self.advance(by: delta)
            }
        }
    }

    private func advance(by delta: TimeInterval) {
        let previousStageIndex = currentStageIndex
        let nextElapsed = min(totalDuration, elapsedSeconds + delta)
        elapsedSeconds = nextElapsed

        if nextElapsed >= totalDuration {
            stopTicker()
            completionCount += 1
        } else if currentStageIndex != previousStageIndex {
            stageTransitionCount += 1
        }
    }

    private func stopTicker() {
        isRunning = false
        tickerTask?.cancel()
        tickerTask = nil
    }
}

enum StageCompletionState: Sendable {
    case upcoming
    case active
    case completed
}
