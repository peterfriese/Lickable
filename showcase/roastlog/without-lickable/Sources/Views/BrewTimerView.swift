import SwiftUI

struct BrewTimerView: View {
    @Environment(BrewTimerModel.self) private var timer
    @State private var showingLogBrewSheet = false

    private var accentColor: Color {
        RoastTheme.color(for: timer.activeRecipe.method)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    recipeSelectorStrip

                    recipeMetaStrip

                    timerDialCard

                    stageTimelineCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(RoastTheme.groupedBackground)
            .navigationTitle("Brew Timer")
            .navigationBarTitleDisplayMode(.large)
            .safeAreaBar(edge: .bottom) {
                timerControlDeck
            }
            .sheet(isPresented: $showingLogBrewSheet) {
                LogBrewSheet(prefill: LogBrewPrefill(from: timer.activeRecipe, elapsedSeconds: Int(timer.elapsedSeconds.rounded())))
            }
            .sensoryFeedback(.impact(weight: .medium, intensity: 0.9), trigger: timer.stageTransitionCount)
            .sensoryFeedback(.success, trigger: timer.completionCount)
            .sensoryFeedback(.selection, trigger: timer.controlTapCount)
        }
    }

    // MARK: - Preset Selector

    private var recipeSelectorStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(timer.availableRecipes) { recipe in
                    let isSelected = recipe.id == timer.activeRecipe.id
                    let tint = RoastTheme.color(for: recipe.method)

                    Button {
                        withAnimation(.snappy(duration: 0.25)) {
                            timer.selectRecipe(recipe)
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: recipe.isCustomFromJournal ? "book.closed.fill" : recipe.method.symbolName)
                                .font(.caption.weight(.semibold))
                            Text(recipe.name)
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .background(
                            isSelected ? tint : RoastTheme.elevatedSurface,
                            in: Capsule()
                        )
                        .overlay {
                            if !isSelected {
                                Capsule()
                                    .strokeBorder(.primary.opacity(0.08), lineWidth: 1)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 2)
        }
    }

    // MARK: - Recipe Telemetry Strip

    private var recipeMetaStrip: some View {
        let recipe = timer.activeRecipe
        return HStack(spacing: 0) {
            metaMetric(label: "Dose", value: BrewFormatting.grams(recipe.doseGrams))
            Divider().frame(height: 28)
            metaMetric(label: "Target", value: BrewFormatting.grams(recipe.yieldGrams))
            Divider().frame(height: 28)
            metaMetric(label: "Ratio", value: recipe.formattedRatio)
            Divider().frame(height: 28)
            metaMetric(label: "Water", value: "\(recipe.waterTempCelsius)°C")
        }
        .padding(.vertical, 12)
        .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func metaMetric(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Main Circular Dial

    private var timerDialCard: some View {
        VStack(spacing: 18) {
            ZStack {
                // Background track
                Circle()
                    .stroke(accentColor.opacity(0.14), lineWidth: 16)

                // Overall progress ring
                Circle()
                    .trim(from: 0, to: timer.overallProgress)
                    .stroke(
                        accentColor,
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.1), value: timer.overallProgress)

                // Inner subtle stage progress ring
                Circle()
                    .inset(by: 20)
                    .stroke(accentColor.opacity(0.10), lineWidth: 5)

                Circle()
                    .inset(by: 20)
                    .trim(from: 0, to: timer.stageProgress)
                    .stroke(
                        accentColor.opacity(0.65),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.1), value: timer.stageProgress)

                // Center Telemetry
                VStack(spacing: 6) {
                    if timer.isCompleted {
                        Label("Brew Complete", systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.green)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.green.opacity(0.14), in: Capsule())
                    } else {
                        Text("STAGE \(timer.currentStageIndex + 1) OF \(timer.activeRecipe.stages.count)")
                            .font(.caption2.weight(.bold))
                            .tracking(0.8)
                            .foregroundStyle(accentColor)
                    }

                    Text(BrewFormatting.duration(timer.elapsedSeconds))
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())

                    HStack(spacing: 4) {
                        Text(timer.isCompleted ? "Total time" : "−\(BrewFormatting.duration(timer.remainingSeconds)) left")
                            .font(.caption.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    // Cumulative target weight pill
                    HStack(spacing: 5) {
                        Image(systemName: "drop.fill")
                            .font(.caption.weight(.semibold))
                        Text("Pour to \(timer.currentStage.targetWeightGrams)g")
                            .font(.subheadline.weight(.bold))
                            .monospacedDigit()
                    }
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(accentColor.opacity(0.14), in: Capsule())
                    .padding(.top, 4)
                }
                .padding(.horizontal, 24)
            }
            .frame(width: 248, height: 248)
            .padding(.top, 8)

            // Active stage instruction banner
            VStack(spacing: 6) {
                HStack {
                    Text(timer.currentStage.name)
                        .font(.headline)
                    Spacer()
                    if !timer.isCompleted {
                        Text("\(BrewFormatting.duration(timer.stageRemainingSeconds)) in stage")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(accentColor)
                    }
                }

                Text(timer.currentStage.instruction)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            if timer.isCompleted {
                Button {
                    showingLogBrewSheet = true
                } label: {
                    Label("Log This Brew to Journal", systemImage: "square.and.pencil")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(accentColor)
                .controlSize(.large)
            }
        }
        .padding(18)
        .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Stage Timeline

    private var stageTimelineCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Pour Schedule")
                    .font(.headline)
                Spacer()
                Text(BrewFormatting.duration(timer.activeRecipe.totalDurationSeconds))
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 10) {
                ForEach(Array(timer.activeRecipe.stages.enumerated()), id: \.element.id) { index, stage in
                    stageRow(index: index, stage: stage)
                }
            }
        }
        .padding(18)
        .background(RoastTheme.elevatedSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func stageRow(index: Int, stage: TimerStage) -> some View {
        let isPast = timer.isCompleted || index < timer.currentStageIndex
        let isCurrent = !timer.isCompleted && index == timer.currentStageIndex

        return VStack(spacing: 8) {
            HStack(spacing: 12) {
                // Status indicator
                ZStack {
                    Circle()
                        .fill(isPast ? Color.green.opacity(0.18) : (isCurrent ? accentColor : Color.secondary.opacity(0.14)))
                        .frame(width: 28, height: 28)

                    if isPast {
                        Image(systemName: "checkmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.green)
                    } else {
                        Text("\(index + 1)")
                            .font(.caption.weight(.bold))
                            .monospacedDigit()
                            .foregroundStyle(isCurrent ? .white : .secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(stage.name)
                        .font(.subheadline.weight(isCurrent ? .bold : .semibold))
                        .foregroundStyle(isPast ? .secondary : .primary)
                    Text(stage.timeRangeFormatted)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(stage.targetWeightGrams)g")
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(isCurrent ? accentColor : (isPast ? .secondary : .primary))
                    Text("cumulative")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if isCurrent {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(accentColor.opacity(0.16))
                        Capsule()
                            .fill(accentColor)
                            .frame(width: max(6, proxy.size.width * timer.stageProgress))
                            .animation(.linear(duration: 0.1), value: timer.stageProgress)
                    }
                }
                .frame(height: 5)
            }
        }
        .padding(12)
        .background(
            isCurrent ? accentColor.opacity(0.08) : Color(.tertiarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay {
            if isCurrent {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(accentColor.opacity(0.35), lineWidth: 1)
            }
        }
    }

    // MARK: - Glass Bottom Control Deck

    private var timerControlDeck: some View {
        GlassEffectContainer(spacing: 14) {
            HStack(spacing: 14) {
                Button {
                    timer.reset()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.title3.weight(.semibold))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .disabled(timer.elapsedSeconds == 0 && !timer.isRunning && !timer.isCompleted)
                .accessibilityLabel("Reset Timer")

                Button {
                    timer.toggleStartPause()
                } label: {
                    Label(
                        timer.isRunning ? "Pause" : (timer.isCompleted ? "Brew Again" : (timer.elapsedSeconds > 0 ? "Resume" : "Start Brew")),
                        systemImage: timer.isRunning ? "pause.fill" : "play.fill"
                    )
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                }
                .buttonStyle(.glassProminent)
                .tint(accentColor)
                .buttonBorderShape(.capsule)
                .accessibilityLabel(timer.isRunning ? "Pause Timer" : "Start Timer")

                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        timer.skipToNextStep()
                    }
                } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.title3.weight(.semibold))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .disabled(!timer.canSkipToNextStep)
                .accessibilityLabel("Skip to Next Stage")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }
}
