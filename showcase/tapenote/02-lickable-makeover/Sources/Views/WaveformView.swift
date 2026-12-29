import SwiftUI

// MARK: - Signature Moment 1: Milled Precision Waveform Scrubber & Optical Time Ruler

struct MiniWaveformView: View {
    let samples: [Double]
    let progress: Double
    var isActive: Bool = false
    var duration: TimeInterval = 1
    var markers: [ChapterMarker] = []

    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @ScaledMetric(relativeTo: .body) private var scaledHeight: CGFloat = 28

    private var displaySamples: [Double] {
        guard !samples.isEmpty else { return Array(repeating: 0.2, count: 40) }
        let targetCount = 56
        guard samples.count > targetCount else { return samples }
        let strideStep = Double(samples.count) / Double(targetCount)
        return (0..<targetCount).map { idx in
            let sampleIndex = min(samples.count - 1, Int(Double(idx) * strideStep))
            return samples[sampleIndex]
        }
    }

    var body: some View {
        let increasedContrast = contrast == .increased
        let hairlineWidth = 1.0 / max(1.0, displayScale)
        let insetX: CGFloat = 2

        Canvas { context, size in
            let bars = displaySamples
            guard !bars.isEmpty, size.width > insetX * 2, size.height > 0 else { return }

            let usableWidth = size.width - insetX * 2
            let spacing: CGFloat = 1.5
            let totalSpacing = spacing * CGFloat(max(0, bars.count - 1))
            let barWidth = max(1.5, (usableWidth - totalSpacing) / CGFloat(bars.count))
            let midY = size.height / 2

            // Center milled hairline axis
            var axis = Path()
            axis.move(to: CGPoint(x: insetX, y: midY))
            axis.addLine(to: CGPoint(x: size.width - insetX, y: midY))
            context.stroke(
                axis,
                with: .color(TapeNoteStyle.hairline(increasedContrast: increasedContrast)),
                lineWidth: hairlineWidth
            )

            let unplayedColor = TapeNoteStyle.unplayedWaveform(
                isActive: isActive,
                increasedContrast: increasedContrast,
                colorScheme: colorScheme
            )

            for idx in bars.indices {
                let raw = min(1, max(0.06, bars[idx]))
                let shaped = pow(raw, 1.15)
                let fraction = Double(idx) / Double(max(1, bars.count - 1))
                let isPlayed = progress > 0 && fraction <= progress
                let barHeight = max(2.5, (size.height - 6) * CGFloat(shaped))
                let x = insetX + CGFloat(idx) * (barWidth + spacing)
                let rect = CGRect(
                    x: x,
                    y: midY - barHeight / 2,
                    width: barWidth,
                    height: barHeight
                )
                let path = Path(roundedRect: rect, cornerRadius: barWidth / 2)
                context.fill(path, with: .color(isPlayed ? .accentColor : unplayedColor))
            }

            // Quiet amber chapter ticks anchored along the top optical edge
            if duration > 0 && !markers.isEmpty {
                for marker in markers {
                    let frac = min(1, max(0, marker.timestamp / duration))
                    let x = insetX + usableWidth * CGFloat(frac)
                    let tickRect = CGRect(x: x - 1, y: 0.5, width: 2, height: 3.5)
                    context.fill(
                        Path(roundedRect: tickRect, cornerRadius: 1),
                        with: .color(TapeNoteStyle.markerTint.opacity(increasedContrast ? 0.95 : 0.78))
                    )
                }
            }

            // Crisp vermilion cue hairline for the active tape on the transport head
            if isActive {
                let playheadX = insetX + usableWidth * CGFloat(min(1, max(0, progress)))
                var cue = Path()
                cue.move(to: CGPoint(x: playheadX, y: 1))
                cue.addLine(to: CGPoint(x: playheadX, y: size.height - 1))
                context.stroke(cue, with: .color(.accentColor), lineWidth: 1.5)
            }
        }
        .frame(height: min(max(24, scaledHeight), 40))
        .accessibilityHidden(true)
    }
}

struct InteractiveWaveformView: View {
    let samples: [Double]
    let duration: TimeInterval
    let currentTime: TimeInterval
    let markers: [ChapterMarker]
    let onSeek: (TimeInterval) -> Void

    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .caption) private var rulerHeight: CGFloat = 24

    @State private var isDragging = false
    @State private var dragTime: TimeInterval? = nil
    @State private var canvasWidth: CGFloat = 1
    @State private var scrubDetentBucket: Int = 0
    @State private var crossedMarkerID: UUID? = nil
    @State private var markerDetentCount: Int = 0

    private let trackInset: CGFloat = 10

    private var effectiveTime: TimeInterval {
        dragTime ?? currentTime
    }

    private var progress: Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, effectiveTime / duration))
    }

    private var rulerInterval: TimeInterval {
        if duration <= 60 { return 10 }
        if duration <= 180 { return 30 }
        if duration <= 420 { return 60 }
        return 120
    }

    private var nearbyMarker: ChapterMarker? {
        guard duration > 0 else { return nil }
        let threshold = max(1.5, duration * 0.014)
        return markers.min { lhs, rhs in
            abs(lhs.timestamp - effectiveTime) < abs(rhs.timestamp - effectiveTime)
        }.flatMap { candidate in
            abs(candidate.timestamp - effectiveTime) <= threshold ? candidate : nil
        }
    }

    var body: some View {
        let increasedContrast = contrast == .increased
        let hairlineWidth = 1.0 / max(1.0, displayScale)
        let activeMarkerID = nearbyMarker?.id

        VStack(spacing: 4) {
            opticalTimeRuler(increasedContrast: increasedContrast, hairlineWidth: hairlineWidth)

            AnimatableWaveformTrack(
                progress: progress,
                samples: samples,
                duration: duration,
                markers: markers,
                rulerInterval: rulerInterval,
                activeMarkerID: activeMarkerID,
                isDragging: isDragging,
                trackInset: trackInset,
                hairlineWidth: hairlineWidth,
                increasedContrast: increasedContrast,
                colorScheme: colorScheme
            )
            .animation(
                reduceMotion || isDragging
                    ? nil
                    : .snappy(duration: 0.24, extraBounce: 0),
                value: progress
            )
            .frame(height: 112)
            .overlay(alignment: .topLeading) {
                if isDragging {
                    scrubLoupe(for: effectiveTime, marker: nearbyMarker)
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.92).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .snappy(duration: 0.16), value: isDragging)
            .onGeometryChange(for: CGFloat.self) { proxy in
                max(1, proxy.size.width)
            } action: { newWidth in
                canvasWidth = newWidth
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        if !isDragging {
                            isDragging = true
                        }
                        let usableWidth = max(1, canvasWidth - trackInset * 2)
                        let localX = value.location.x - trackInset
                        let fraction = min(1, max(0, Double(localX / usableWidth)))
                        let target = fraction * duration
                        dragTime = target

                        let bucket = Int(target / 5)
                        if bucket != scrubDetentBucket {
                            scrubDetentBucket = bucket
                        }

                        // Chapter marker tactile detent
                        let snapThreshold = max(1.2, duration * 0.012)
                        let hitMarker = markers.first { abs($0.timestamp - target) <= snapThreshold }
                        if hitMarker?.id != crossedMarkerID {
                            crossedMarkerID = hitMarker?.id
                            if hitMarker != nil {
                                markerDetentCount += 1
                            }
                        }

                        onSeek(target)
                    }
                    .onEnded { value in
                        let usableWidth = max(1, canvasWidth - trackInset * 2)
                        let localX = value.location.x - trackInset
                        let fraction = min(1, max(0, Double(localX / usableWidth)))
                        let finalTime = fraction * duration
                        dragTime = nil
                        isDragging = false
                        crossedMarkerID = nil
                        onSeek(finalTime)
                    }
            )
            .sensoryFeedback(.selection, trigger: scrubDetentBucket)
            .sensoryFeedback(.impact(flexibility: .rigid, intensity: 0.6), trigger: markerDetentCount)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Waveform scrubber")
        .accessibilityValue("\(TimecodeFormatter.formatAccessible(effectiveTime, includeTenths: true)) of \(TimecodeFormatter.formatAccessible(duration, includeTenths: true))")
        .accessibilityHint("Swipe up or down to scrub in 5-second steps")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                onSeek(min(duration, currentTime + 5))
            case .decrement:
                onSeek(max(0, currentTime - 5))
            @unknown default:
                break
            }
        }
    }

    @ViewBuilder
    private func scrubLoupe(for time: TimeInterval, marker: ChapterMarker?) -> some View {
        let usableWidth = max(1, canvasWidth - trackInset * 2)
        let rawX = trackInset + usableWidth * CGFloat(progress)
        let approxHalfWidth: CGFloat = marker != nil ? 76 : 42
        let clampedX = min(max(approxHalfWidth, rawX), max(approxHalfWidth, canvasWidth - approxHalfWidth))

        HStack(spacing: 6) {
            Text(TimecodeFormatter.formatPrecise(time))
                .font(.caption.weight(.semibold).monospacedDigit())
                .fontDesign(.monospaced)
                .foregroundStyle(.primary)
                .contentTransition(.numericText())

            if let marker {
                Circle()
                    .fill(TapeNoteStyle.markerTint)
                    .frame(width: 5, height: 5)
                Text(marker.title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color(.secondarySystemGroupedBackground), in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(TapeNoteStyle.hairline(increasedContrast: contrast == .increased), lineWidth: 1)
        )
        .frame(maxWidth: max(120, canvasWidth - 16))
        .position(x: clampedX, y: -14)
        .allowsHitTesting(false)
    }

    private func opticalTimeRuler(increasedContrast: Bool, hairlineWidth: CGFloat) -> some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height
            guard width > trackInset * 2, height > 0, duration > 0 else { return }

            let usableWidth = width - trackInset * 2
            let majorStep = rulerInterval
            let minorCount = 4
            let minorStep = majorStep / Double(minorCount)
            let totalMinorTicks = Int((duration / minorStep).rounded(.down))
            var lastDrawnLabelMaxX: CGFloat = -.infinity

            // Bottom calibration baseline rule
            var rule = Path()
            rule.move(to: CGPoint(x: trackInset, y: height - hairlineWidth / 2))
            rule.addLine(to: CGPoint(x: width - trackInset, y: height - hairlineWidth / 2))
            context.stroke(
                rule,
                with: .color(TapeNoteStyle.hairline(increasedContrast: increasedContrast)),
                lineWidth: hairlineWidth
            )

            for tick in 0...totalMinorTicks {
                let time = Double(tick) * minorStep
                let fraction = min(1, max(0, time / duration))
                let x = trackInset + usableWidth * CGFloat(fraction)
                let isMajor = tick.isMultiple(of: minorCount)
                let isMid = !isMajor && tick.isMultiple(of: minorCount / 2)

                let tickHeight: CGFloat = isMajor ? 7.5 : (isMid ? 5.0 : 3.0)
                var line = Path()
                line.move(to: CGPoint(x: x, y: height - tickHeight))
                line.addLine(to: CGPoint(x: x, y: height))

                let tickOpacity: Double
                if isMajor {
                    tickOpacity = increasedContrast ? 0.88 : 0.62
                } else if isMid {
                    tickOpacity = increasedContrast ? 0.62 : 0.40
                } else {
                    tickOpacity = increasedContrast ? 0.42 : 0.24
                }

                context.stroke(
                    line,
                    with: .color(TapeNoteStyle.instrumentInk.opacity(tickOpacity)),
                    lineWidth: isMajor ? max(1, hairlineWidth * 2) : max(0.75, hairlineWidth)
                )

                if isMajor {
                    let labelText = Text(TimecodeFormatter.formatCompact(time))
                        .font(.caption.monospacedDigit())
                        .fontDesign(.monospaced)
                        .foregroundStyle(TapeNoteStyle.instrumentInk.opacity(increasedContrast ? 0.95 : 0.78))
                    let resolved = context.resolve(labelText)
                    let textSize = resolved.measure(in: CGSize(width: 140, height: 60))
                    let clampedX = min(max(trackInset + textSize.width / 2, x), width - trackInset - textSize.width / 2)
                    let labelMinX = clampedX - textSize.width / 2

                    if labelMinX >= lastDrawnLabelMaxX + 10 {
                        let labelY = max(textSize.height / 2, height - tickHeight - textSize.height / 2 - 2)
                        context.draw(
                            resolved,
                            at: CGPoint(x: clampedX, y: labelY),
                            anchor: .center
                        )
                        lastDrawnLabelMaxX = clampedX + textSize.width / 2
                    }
                }
            }
        }
        .frame(height: min(max(24, rulerHeight), 58))
        .accessibilityHidden(true)
    }
}

/// iOS 26 `@Animatable` precision waveform track enabling smooth 120fps ProMotion
/// spring-damped playhead interpolation inside `Canvas` when seeking or jumping markers.
@Animatable
private struct AnimatableWaveformTrack: View {
    var progress: Double
    @AnimatableIgnored var samples: [Double]
    @AnimatableIgnored var duration: TimeInterval
    @AnimatableIgnored var markers: [ChapterMarker]
    @AnimatableIgnored var rulerInterval: TimeInterval
    @AnimatableIgnored var activeMarkerID: UUID?
    @AnimatableIgnored var isDragging: Bool
    @AnimatableIgnored var trackInset: CGFloat
    @AnimatableIgnored var hairlineWidth: CGFloat
    @AnimatableIgnored var increasedContrast: Bool
    @AnimatableIgnored var colorScheme: ColorScheme

    var body: some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height
            guard width > trackInset * 2, height > 16 else { return }

            let usableWidth = width - trackInset * 2
            let railTop: CGFloat = 8
            let railBottom: CGFloat = height - 6
            let trackRect = CGRect(
                x: 0,
                y: railTop,
                width: width,
                height: railBottom - railTop
            )
            let midY = trackRect.midY

            // Quiet milled acoustic window
            let windowPath = Path(roundedRect: trackRect, cornerRadius: 10)
            context.fill(
                windowPath,
                with: .color(TapeNoteStyle.opticalTrackSurface(colorScheme: colorScheme, increasedContrast: increasedContrast))
            )
            context.stroke(
                windowPath,
                with: .color(TapeNoteStyle.hairline(increasedContrast: increasedContrast)),
                lineWidth: hairlineWidth
            )

            // Subtle vertical minute grid hairlines aligned with optical ruler
            if duration > 0 && rulerInterval > 0 {
                let majorCount = Int((duration / rulerInterval).rounded(.down))
                let guideOpacity = increasedContrast ? 0.16 : 0.08
                for step in 1...max(1, majorCount) {
                    let t = Double(step) * rulerInterval
                    guard t < duration else { break }
                    let gx = trackInset + usableWidth * CGFloat(t / duration)
                    var guide = Path()
                    guide.move(to: CGPoint(x: gx, y: railTop + 1))
                    guide.addLine(to: CGPoint(x: gx, y: railBottom - 1))
                    context.stroke(
                        guide,
                        with: .color(TapeNoteStyle.instrumentInk.opacity(guideOpacity)),
                        lineWidth: hairlineWidth
                    )
                }
            }

            // Center zero-crossing optical axis
            var baseline = Path()
            baseline.move(to: CGPoint(x: trackInset, y: midY))
            baseline.addLine(to: CGPoint(x: width - trackInset, y: midY))
            context.stroke(
                baseline,
                with: .color(TapeNoteStyle.hairline(increasedContrast: increasedContrast)),
                lineWidth: hairlineWidth
            )

            // Milled precision waveform bars
            let barCount = max(1, samples.count)
            let spacing: CGFloat = 1.75
            let totalSpacing = spacing * CGFloat(max(0, barCount - 1))
            let barWidth = max(1.5, (usableWidth - totalSpacing) / CGFloat(barCount))
            let maxBarHeight = (railBottom - railTop) - 18

            let unplayedColor = TapeNoteStyle.unplayedWaveform(
                isActive: true,
                increasedContrast: increasedContrast,
                colorScheme: colorScheme
            )

            for idx in samples.indices {
                let raw = min(1, max(0.06, samples[idx]))
                let shaped = pow(raw, 1.12)
                let barFraction = Double(idx) / Double(max(1, barCount - 1))
                let isPlayed = progress > 0 && barFraction <= progress
                let barHeight = max(5, maxBarHeight * CGFloat(shaped))
                let x = trackInset + CGFloat(idx) * (barWidth + spacing)
                let rect = CGRect(
                    x: x,
                    y: midY - barHeight / 2,
                    width: barWidth,
                    height: barHeight
                )
                let barPath = Path(roundedRect: rect, cornerRadius: barWidth / 2)
                context.fill(
                    barPath,
                    with: .color(isPlayed ? .accentColor : unplayedColor)
                )
            }

            // Tactile chapter marker pins — delicate hairline stems + precision diamond heads seated on top rail
            for marker in markers {
                let markerFraction = duration > 0 ? min(1, max(0, marker.timestamp / duration)) : 0
                let xPos = trackInset + usableWidth * CGFloat(markerFraction)
                let isHighlighted = marker.id == activeMarkerID

                var stem = Path()
                stem.move(to: CGPoint(x: xPos, y: railTop + 1))
                stem.addLine(to: CGPoint(x: xPos, y: railBottom - 1))
                context.stroke(
                    stem,
                    with: .color(TapeNoteStyle.markerTint.opacity(isHighlighted ? 0.95 : (increasedContrast ? 0.78 : 0.56))),
                    lineWidth: isHighlighted ? 1.5 : 1.0
                )

                // Precision diamond pin seated cleanly on the top rail
                let halfDiag: CGFloat = isHighlighted ? 4.5 : 3.5
                var diamond = Path()
                diamond.move(to: CGPoint(x: xPos, y: railTop - halfDiag))
                diamond.addLine(to: CGPoint(x: xPos + halfDiag, y: railTop))
                diamond.addLine(to: CGPoint(x: xPos, y: railTop + halfDiag))
                diamond.addLine(to: CGPoint(x: xPos - halfDiag, y: railTop))
                diamond.closeSubpath()
                context.fill(diamond, with: .color(TapeNoteStyle.markerTint))
            }

            // Precision vermilion playhead needle & inverted chamfered pointer cap on the exact same top rail
            let playheadX = trackInset + usableWidth * CGFloat(min(1, max(0, progress)))
            var needle = Path()
            needle.move(to: CGPoint(x: playheadX, y: railTop))
            needle.addLine(to: CGPoint(x: playheadX, y: railBottom + 2))
            context.stroke(
                needle,
                with: .color(.accentColor),
                lineWidth: isDragging ? 2.25 : 1.75
            )

            let capHalfWidth: CGFloat = isDragging ? 5.5 : 4.5
            let capTop: CGFloat = railTop - (isDragging ? 7.5 : 6.0)
            var cap = Path()
            cap.move(to: CGPoint(x: playheadX - capHalfWidth, y: capTop))
            cap.addLine(to: CGPoint(x: playheadX + capHalfWidth, y: capTop))
            cap.addLine(to: CGPoint(x: playheadX + capHalfWidth, y: capTop + 3.0))
            cap.addLine(to: CGPoint(x: playheadX, y: railTop + 2.0))
            cap.addLine(to: CGPoint(x: playheadX - capHalfWidth, y: capTop + 3.0))
            cap.closeSubpath()
            context.fill(cap, with: .color(.accentColor))
        }
    }
}

struct TrimWaveformPreview: View {
    let samples: [Double]
    let duration: TimeInterval
    let trimStart: TimeInterval
    let trimEnd: TimeInterval

    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let increasedContrast = contrast == .increased
        let hairlineWidth = 1.0 / max(1.0, displayScale)
        let insetX: CGFloat = 6

        Canvas { context, size in
            let width = size.width
            let height = size.height
            guard width > insetX * 2, height > 0 else { return }

            let usableWidth = width - insetX * 2
            let startFrac = duration > 0 ? min(1, max(0, trimStart / duration)) : 0
            let endFrac = duration > 0 ? min(1, max(startFrac, trimEnd / duration)) : 1
            let startX = insetX + usableWidth * CGFloat(startFrac)
            let endX = insetX + usableWidth * CGFloat(endFrac)
            let barCount = max(1, samples.count)
            let spacing: CGFloat = 1.75
            let barWidth = max(1.5, (usableWidth - spacing * CGFloat(max(0, barCount - 1))) / CGFloat(barCount))
            let midY = height / 2

            // Quiet acoustic track background
            let trackPath = Path(roundedRect: CGRect(x: 0, y: 2, width: width, height: height - 4), cornerRadius: 10)
            context.fill(
                trackPath,
                with: .color(TapeNoteStyle.opticalTrackSurface(colorScheme: colorScheme, increasedContrast: increasedContrast))
            )
            context.stroke(
                trackPath,
                with: .color(TapeNoteStyle.hairline(increasedContrast: increasedContrast)),
                lineWidth: hairlineWidth
            )

            // Selection region highlight
            let selectionRect = CGRect(
                x: startX,
                y: 2,
                width: max(6, endX - startX),
                height: height - 4
            )
            let selectionPath = Path(roundedRect: selectionRect, cornerRadius: 8)
            context.fill(selectionPath, with: .color(Color.accentColor.opacity(increasedContrast ? 0.16 : 0.09)))

            let excludedColor = TapeNoteStyle.unplayedWaveform(
                isActive: false,
                increasedContrast: increasedContrast,
                colorScheme: colorScheme
            )

            // Waveform bars
            for idx in samples.indices {
                let value = min(1, max(0.08, samples[idx]))
                let frac = Double(idx) / Double(max(1, barCount - 1))
                let inside = frac >= startFrac && frac <= endFrac
                let barHeight = max(5, (height - 20) * CGFloat(value))
                let x = insetX + CGFloat(idx) * (barWidth + spacing)
                let rect = CGRect(
                    x: x,
                    y: midY - barHeight / 2,
                    width: barWidth,
                    height: barHeight
                )
                context.fill(
                    Path(roundedRect: rect, cornerRadius: barWidth / 2),
                    with: .color(inside ? .accentColor : excludedColor)
                )
            }

            // Crisp milled trim frame and vertical grab bars
            context.stroke(selectionPath, with: .color(.accentColor), lineWidth: increasedContrast ? 2.25 : 1.75)

            for handleX in [startX + 4, endX - 4] {
                var grip = Path()
                grip.move(to: CGPoint(x: handleX, y: midY - 9))
                grip.addLine(to: CGPoint(x: handleX, y: midY + 9))
                context.stroke(grip, with: .color(.accentColor.opacity(0.65)), lineWidth: 1.5)
            }
        }
        .frame(height: 86)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Trim waveform preview")
        .accessibilityValue("Kept range from \(TimecodeFormatter.formatAccessible(trimStart)) to \(TimecodeFormatter.formatAccessible(trimEnd))")
    }
}

/// Calibrated Dieter Rams / Braun / Nagra segmented optical VU meter with dB scale
/// and decaying peak-hold caps.
struct AcousticVUMeterCanvas: View {
    let levels: [Double]
    let peakHolds: [Double]
    let isRecording: Bool

    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast

    private let dBMarks: [(label: String, fraction: CGFloat, isCaution: Bool, isClip: Bool)] = [
        ("0", 0.92, false, true),
        ("-6", 0.72, true, false),
        ("-12", 0.48, false, false),
        ("-24", 0.22, false, false)
    ]

    var body: some View {
        let increasedContrast = contrast == .increased
        let hairlineWidth = 1.0 / max(1.0, displayScale)

        Canvas { context, size in
            let width = size.width
            let height = size.height
            guard width > 44, height > 24, !levels.isEmpty else { return }

            let scaleRailWidth: CGFloat = 30
            let meterInsetTop: CGFloat = 8
            let meterInsetBottom: CGFloat = 8
            let meterInsetRight: CGFloat = 8
            let meterRect = CGRect(
                x: scaleRailWidth,
                y: meterInsetTop,
                width: width - scaleRailWidth - meterInsetRight,
                height: height - meterInsetTop - meterInsetBottom
            )

            // Recessed milled meter faceplate
            let outerRect = CGRect(x: 0, y: 0, width: width, height: height)
            let outerPath = Path(roundedRect: outerRect, cornerRadius: 10)
            context.fill(
                outerPath,
                with: .color(TapeNoteStyle.opticalTrackSurface(colorScheme: colorScheme, increasedContrast: increasedContrast))
            )
            context.stroke(
                outerPath,
                with: .color(TapeNoteStyle.hairline(increasedContrast: increasedContrast)),
                lineWidth: hairlineWidth
            )

            // Calibrated dB reference scale & horizontal hairlines
            for mark in dBMarks {
                let y = meterRect.maxY - meterRect.height * mark.fraction
                var rule = Path()
                rule.move(to: CGPoint(x: meterRect.minX, y: y))
                rule.addLine(to: CGPoint(x: meterRect.maxX, y: y))

                let lineColor: Color
                if mark.isClip {
                    lineColor = Color.accentColor.opacity(increasedContrast ? 0.55 : 0.30)
                } else if mark.isCaution {
                    lineColor = TapeNoteStyle.markerTint.opacity(increasedContrast ? 0.55 : 0.30)
                } else {
                    lineColor = TapeNoteStyle.hairline(increasedContrast: increasedContrast)
                }
                context.stroke(rule, with: .color(lineColor), lineWidth: hairlineWidth)

                let labelColor: Color = mark.isClip
                    ? Color.accentColor.opacity(increasedContrast ? 1.0 : 0.85)
                    : TapeNoteStyle.instrumentInk.opacity(increasedContrast ? 0.92 : 0.70)
                let labelText = Text(mark.label)
                    .font(.caption.monospacedDigit())
                    .fontDesign(.monospaced)
                    .foregroundStyle(labelColor)
                let resolved = context.resolve(labelText)
                context.draw(
                    resolved,
                    at: CGPoint(x: scaleRailWidth - 5, y: y),
                    anchor: .trailing
                )
            }

            // Segmented LED-style milled VU columns + floating peak-hold caps
            let columnSpacing: CGFloat = 3
            let totalSpacing = columnSpacing * CGFloat(max(0, levels.count - 1))
            let barWidth = max(2.5, (meterRect.width - totalSpacing) / CGFloat(levels.count))
            let segmentHeight: CGFloat = 3.0
            let segmentGap: CGFloat = 1.5
            let segmentStep = segmentHeight + segmentGap
            let segmentCount = max(4, Int((meterRect.height / segmentStep).rounded(.down)))

            let pausedColor = TapeNoteStyle.unplayedWaveform(
                isActive: false,
                increasedContrast: increasedContrast,
                colorScheme: colorScheme
            )
            let unlitSegmentColor = TapeNoteStyle.instrumentInk.opacity(increasedContrast ? 0.14 : 0.08)

            for idx in levels.indices {
                let level = min(1, max(0.04, levels[idx]))
                let peak = idx < peakHolds.count ? min(1, max(level, peakHolds[idx])) : level
                let litCount = max(1, Int((Double(segmentCount) * level).rounded()))
                let peakSegment = min(segmentCount - 1, Int((Double(segmentCount) * peak).rounded(.down)))
                let x = meterRect.minX + CGFloat(idx) * (barWidth + columnSpacing)

                for seg in 0..<segmentCount {
                    let segFraction = Double(seg + 1) / Double(segmentCount)
                    let segY = meterRect.maxY - CGFloat(seg + 1) * segmentStep + segmentGap
                    let segRect = CGRect(x: x, y: segY, width: barWidth, height: segmentHeight)
                    let segPath = Path(roundedRect: segRect, cornerRadius: 1.0)

                    if seg < litCount {
                        let color: Color
                        if !isRecording {
                            color = pausedColor
                        } else if segFraction > 0.82 {
                            color = .accentColor
                        } else if segFraction > 0.58 {
                            color = TapeNoteStyle.markerTint
                        } else {
                            color = TapeNoteStyle.acousticSafe
                        }
                        context.fill(segPath, with: .color(color))
                    } else if seg == peakSegment && isRecording && peak > 0.16 {
                        // Precision peak-hold cap
                        let peakColor: Color = segFraction > 0.82
                            ? .accentColor
                            : (segFraction > 0.58 ? TapeNoteStyle.markerTint : TapeNoteStyle.acousticSafe)
                        context.fill(segPath, with: .color(peakColor.opacity(0.92)))
                    } else {
                        context.fill(segPath, with: .color(unlitSegmentColor))
                    }
                }
            }
        }
        .frame(height: 92)
        .accessibilityHidden(true)
    }
}
