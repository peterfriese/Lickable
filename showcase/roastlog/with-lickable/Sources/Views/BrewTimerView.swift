import SwiftUI

struct BrewTimerView: View {
    @Environment(BrewTimerModel.self) private var timer
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @ScaledMetric(relativeTo: .largeTitle) private var scaledRingDiameter: CGFloat = 246

    private var presetBinding: Binding<BrewPreset> {
        Binding(
            get: { timer.selectedPreset },
            set: { newPreset in
                timer.selectPreset(newPreset)
            }
        )
    }

    private var ringDiameter: CGFloat {
        min(max(scaledRingDiameter, 210), 296)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    presetPickerSection

                    recipeHeader

                    PourOverRingView(
                        recipe: timer.recipe,
                        elapsedSeconds: timer.elapsedSeconds,
                        currentStage: timer.currentStage,
                        stageRemainingSeconds: timer.stageRemainingSeconds,
                        cumulativeTargetWaterGrams: timer.cumulativeTargetWaterGrams,
                        isCompleted: timer.isCompleted,
                        diameter: ringDiameter
                    )
                    .padding(.vertical, 4)

                    stagesSection
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Brew Timer")
            .safeAreaBar(edge: .bottom) {
                transportControls
                    .padding(.horizontal)
                    .padding(.vertical, 10)
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: timer.stageTransitionCount)
            .sensoryFeedback(.success, trigger: timer.completionCount)
            .sensoryFeedback(.selection, trigger: timer.controlTapCount)
        }
    }

    private var presetPickerSection: some View {
        Picker("Preset Recipe", selection: presetBinding) {
            ForEach(BrewPreset.allCases) { preset in
                Text(preset.shortLabel)
                    .tag(preset)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Brew preset recipe")
    }

    private var recipeHeader: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Label(timer.recipe.method.rawValue, systemImage: timer.recipe.method.systemImage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)

                if timer.isUsingCustomBrewRecipe {
                    Text("· Journal Recipe")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Text(timer.recipe.title)
                .font(.title3.bold())
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)

            Text(timer.recipe.formattedParameters)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var stagesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pour Stages")
                .font(.headline)
                .foregroundStyle(.primary)
                .padding(.horizontal, 4)

            VStack(spacing: 10) {
                ForEach(timer.recipe.stages) { stage in
                    BrewStageRowView(
                        stage: stage,
                        status: timer.stageStatus(for: stage),
                        progress: timer.currentStage?.id == stage.id ? timer.stageProgress : (timer.stageStatus(for: stage) == .completed ? 1 : 0)
                    )
                }
            }
        }
        .frame(maxWidth: 680)
    }

    private var transportControls: some View {
        GlassEffectContainer(spacing: 16) {
            HStack(spacing: 16) {
                Button {
                    withAnimation(reduceMotion ? .default : .snappy) {
                        timer.reset()
                    }
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.title3.weight(.semibold))
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .disabled(timer.elapsedSeconds == 0 && !timer.isRunning)
                .accessibilityLabel("Reset timer")

                Button {
                    withAnimation(reduceMotion ? .default : .snappy) {
                        timer.toggleStartPause()
                    }
                } label: {
                    Label(primaryButtonTitle, systemImage: timer.isRunning ? "pause.fill" : "play.fill")
                        .font(.headline)
                        .frame(minWidth: 148, minHeight: 48)
                }
                .buttonStyle(.glassProminent)
                .tint(Color.accentColor)
                .buttonBorderShape(.capsule)

                Button {
                    withAnimation(reduceMotion ? .default : .snappy) {
                        timer.skipToNextStage()
                    }
                } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.title3.weight(.semibold))
                        .frame(width: 48, height: 48)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .disabled(!timer.canSkipStage)
                .accessibilityLabel("Skip to next stage")
            }
        }
    }

    private var primaryButtonTitle: String {
        if timer.isRunning {
            return "Pause"
        }
        if timer.isCompleted {
            return "Brew Again"
        }
        if timer.elapsedSeconds > 0 {
            return "Resume"
        }
        return "Start Brew"
    }
}

private struct PourOverRingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let recipe: BrewTimerRecipe
    let elapsedSeconds: TimeInterval
    let currentStage: BrewStage?
    let stageRemainingSeconds: Int
    let cumulativeTargetWaterGrams: Int
    let isCompleted: Bool
    let diameter: CGFloat

    private let ringStrokeWidth: CGFloat = 15
    private let segmentGap: Double = 0.014

    private var totalDuration: Double {
        max(1, Double(recipe.totalDurationSeconds))
    }

    private var activeStageColor: Color {
        if isCompleted {
            return Color("RoastGold")
        }
        return currentStage?.accent.color ?? Color.accentColor
    }

    var body: some View {
        ZStack {
            ForEach(recipe.stages) { stage in
                let bounds = segmentBounds(for: stage)
                let fillEnd = filledSegmentEnd(for: stage, bounds: bounds)

                Circle()
                    .trim(from: bounds.start, to: bounds.end)
                    .stroke(
                        stage.accent.color.opacity(0.22),
                        style: StrokeStyle(lineWidth: ringStrokeWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                if fillEnd > bounds.start {
                    Circle()
                        .trim(from: bounds.start, to: fillEnd)
                        .stroke(
                            stage.accent.color,
                            style: StrokeStyle(lineWidth: ringStrokeWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(reduceMotion ? .none : .linear(duration: 0.12), value: elapsedSeconds)
                }
            }

            VStack(spacing: 6) {
                Text(isCompleted ? "Brew Complete" : (currentStage?.name ?? "Ready"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(activeStageColor)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)

                Text(Brew.formatDuration(min(recipe.totalDurationSeconds, Int(floor(elapsedSeconds)))))
                    .font(.largeTitle.weight(.bold))
                    .fontDesign(.rounded)
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                Text(secondaryTimeLabel)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                Label("\(cumulativeTargetWaterGrams)g target", systemImage: "drop.fill")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(activeStageColor)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .padding(.top, 4)
            }
            .padding(.horizontal, 28)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    private var secondaryTimeLabel: String {
        if isCompleted {
            return "Total \(Brew.formatDuration(recipe.totalDurationSeconds))"
        }
        return "\(Brew.formatDuration(stageRemainingSeconds)) left in stage"
    }

    private var accessibilitySummary: String {
        let elapsedFormatted = Brew.formatDuration(min(recipe.totalDurationSeconds, Int(floor(elapsedSeconds))))
        if isCompleted {
            return "Brew complete. Total time \(elapsedFormatted). Target water weight \(cumulativeTargetWaterGrams) grams."
        }
        let stageName = currentStage?.name ?? "Brew"
        let remaining = Brew.formatDuration(stageRemainingSeconds)
        return "\(stageName) stage. Elapsed \(elapsedFormatted). \(remaining) remaining in stage. Target cumulative water weight \(cumulativeTargetWaterGrams) grams."
    }

    private func segmentBounds(for stage: BrewStage) -> (start: Double, end: Double) {
        let rawStart = Double(stage.startSecond) / totalDuration
        let rawEnd = Double(stage.endSecond) / totalDuration
        let halfGap = segmentGap / 2
        let start = min(rawStart + halfGap, rawEnd)
        let end = max(start, rawEnd - halfGap)
        return (start, end)
    }

    private func filledSegmentEnd(for stage: BrewStage, bounds: (start: Double, end: Double)) -> Double {
        let stageStart = Double(stage.startSecond)
        let stageEnd = Double(stage.endSecond)
        guard elapsedSeconds > stageStart else { return bounds.start }
        if elapsedSeconds >= stageEnd {
            return bounds.end
        }
        let fraction = (elapsedSeconds - stageStart) / max(1, stageEnd - stageStart)
        return bounds.start + (bounds.end - bounds.start) * fraction
    }
}

private struct BrewStageRowView: View {
    let stage: BrewStage
    let status: StageCompletionState
    let progress: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                stageIndicator
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(stage.name)
                            .font(.headline)
                            .foregroundStyle(status == .upcoming ? .secondary : .primary)

                        Spacer(minLength: 8)

                        Text("\(stage.targetCumulativeGrams)g")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(status == .active ? stage.accent.color : .secondary)
                            .monospacedDigit()
                    }

                    Text(stage.formattedWindow)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()

                    Text(stage.instruction)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if status == .active {
                ProgressView(value: progress)
                    .tint(stage.accent.color)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            if status == .active {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(stage.accent.color.opacity(0.45), lineWidth: 1.5)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var stageIndicator: some View {
        switch status {
        case .completed:
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(stage.accent.color)
                .accessibilityLabel("Completed")
        case .active:
            Image(systemName: "drop.fill")
                .font(.title3)
                .foregroundStyle(stage.accent.color)
                .accessibilityLabel("Active stage")
        case .upcoming:
            Image(systemName: "circle")
                .font(.title3)
                .foregroundStyle(.tertiary)
                .accessibilityLabel("Upcoming")
        }
    }
}
