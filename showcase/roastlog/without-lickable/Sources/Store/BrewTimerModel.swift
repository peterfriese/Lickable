import Foundation
import Observation

@Observable
@MainActor
final class BrewTimerModel {
    var activeRecipe: TimerRecipe = .v60Classic
    var customRecipe: TimerRecipe?
    var elapsedSeconds: Double = 0
    var isRunning: Bool = false
    var isCompleted: Bool = false

    /// Monotonically increasing counters used to trigger SwiftUI sensoryFeedback
    var stageTransitionCount: Int = 0
    var completionCount: Int = 0
    var controlTapCount: Int = 0

    private var timerTask: Task<Void, Never>?
    private var runStartInstant: ContinuousClock.Instant?
    private var accumulatedSecondsBeforeRun: Double = 0
    private var lastObservedStageIndex: Int = 0

    var availableRecipes: [TimerRecipe] {
        if let customRecipe {
            return [customRecipe] + TimerRecipe.presets
        }
        return TimerRecipe.presets
    }

    var totalDurationSeconds: Double {
        Double(max(activeRecipe.totalDurationSeconds, 1))
    }

    var remainingSeconds: Double {
        max(0, totalDurationSeconds - elapsedSeconds)
    }

    var overallProgress: Double {
        min(max(elapsedSeconds / totalDurationSeconds, 0), 1)
    }

    var currentStageIndex: Int {
        guard !activeRecipe.stages.isEmpty else { return 0 }
        if isCompleted || elapsedSeconds >= totalDurationSeconds {
            return activeRecipe.stages.count - 1
        }
        if let idx = activeRecipe.stages.firstIndex(where: { elapsedSeconds < Double($0.endSeconds) }) {
            return idx
        }
        return activeRecipe.stages.count - 1
    }

    var currentStage: TimerStage {
        activeRecipe.stages[currentStageIndex]
    }

    var nextStage: TimerStage? {
        let nextIndex = currentStageIndex + 1
        guard nextIndex < activeRecipe.stages.count else { return nil }
        return activeRecipe.stages[nextIndex]
    }

    var stageElapsedSeconds: Double {
        let stage = currentStage
        return min(max(elapsedSeconds - Double(stage.startSeconds), 0), Double(stage.durationSeconds))
    }

    var stageRemainingSeconds: Double {
        let stage = currentStage
        return max(0, Double(stage.endSeconds) - elapsedSeconds)
    }

    var stageProgress: Double {
        let stage = currentStage
        return min(max(stageElapsedSeconds / Double(stage.durationSeconds), 0), 1)
    }

    var canSkipToNextStep: Bool {
        !isCompleted && !activeRecipe.stages.isEmpty
    }

    func selectRecipe(_ recipe: TimerRecipe) {
        stopTask()
        activeRecipe = recipe
        if !recipe.isCustomFromJournal && customRecipe?.id == recipe.id {
            customRecipe = nil
        }
        resetState()
        controlTapCount += 1
    }

    func loadFromBrew(_ brew: Brew) {
        let recipe = brew.toTimerRecipe()
        stopTask()
        customRecipe = recipe
        activeRecipe = recipe
        resetState()
    }

    func toggleStartPause() {
        controlTapCount += 1
        if isCompleted {
            resetState()
            start()
        } else if isRunning {
            pause()
        } else {
            start()
        }
    }

    func start() {
        guard !isRunning else { return }
        if isCompleted {
            resetState()
        }
        isRunning = true
        accumulatedSecondsBeforeRun = elapsedSeconds
        runStartInstant = ContinuousClock.now
        lastObservedStageIndex = currentStageIndex

        timerTask?.cancel()
        timerTask = Task { [weak self] in
            let clock = ContinuousClock()
            while !Task.isCancelled {
                try? await clock.sleep(for: .milliseconds(100))
                guard !Task.isCancelled, let self else { break }
                self.tick()
            }
        }
    }

    func pause() {
        guard isRunning else { return }
        tick()
        stopTask()
        isRunning = false
        accumulatedSecondsBeforeRun = elapsedSeconds
    }

    func reset() {
        controlTapCount += 1
        stopTask()
        resetState()
    }

    func skipToNextStep() {
        guard canSkipToNextStep else { return }
        let stages = activeRecipe.stages
        let nextIndex = currentStageIndex + 1

        if nextIndex < stages.count {
            let newElapsed = Double(stages[nextIndex].startSeconds)
            elapsedSeconds = newElapsed
            accumulatedSecondsBeforeRun = newElapsed
            runStartInstant = isRunning ? ContinuousClock.now : nil
            lastObservedStageIndex = nextIndex
            stageTransitionCount += 1
        } else {
            completeTimer()
        }
    }

    private func tick() {
        guard isRunning, let startInstant = runStartInstant else { return }
        let delta = ContinuousClock.now - startInstant
        let deltaSeconds = Double(delta.components.seconds) + Double(delta.components.attoseconds) / 1e18
        let updated = accumulatedSecondsBeforeRun + deltaSeconds

        if updated >= totalDurationSeconds {
            completeTimer()
            return
        }

        elapsedSeconds = updated
        let newStageIndex = currentStageIndex
        if newStageIndex != lastObservedStageIndex {
            lastObservedStageIndex = newStageIndex
            stageTransitionCount += 1
        }
    }

    private func completeTimer() {
        elapsedSeconds = totalDurationSeconds
        accumulatedSecondsBeforeRun = totalDurationSeconds
        isRunning = false
        isCompleted = true
        lastObservedStageIndex = max(0, activeRecipe.stages.count - 1)
        stopTask()
        completionCount += 1
    }

    private func resetState() {
        elapsedSeconds = 0
        accumulatedSecondsBeforeRun = 0
        runStartInstant = nil
        isRunning = false
        isCompleted = false
        lastObservedStageIndex = 0
    }

    private func stopTask() {
        timerTask?.cancel()
        timerTask = nil
    }
}
