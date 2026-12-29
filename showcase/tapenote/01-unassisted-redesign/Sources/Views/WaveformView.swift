import SwiftUI

// MARK: - Library Row Mini Waveform (Canvas)

struct MiniWaveformView: View {
    let samples: [Double]
    let progress: Double
    let isActive: Bool
    let accentColor: Color
    var markers: [ChapterMarker] = []
    var duration: TimeInterval = 0

    private var displaySamples: [Double] {
        guard !samples.isEmpty else { return Array(repeating: 0.2, count: 48) }
        let targetCount = 56
        if samples.count <= targetCount { return samples }
        let step = Double(samples.count) / Double(targetCount)
        return (0..<targetCount).map { idx in
            let sampleIndex = min(samples.count - 1, Int(Double(idx) * step))
            return samples[sampleIndex]
        }
    }

    var body: some View {
        Canvas { context, size in
            let bars = displaySamples
            guard !bars.isEmpty, size.width > 0, size.height > 0 else { return }

            let count = bars.count
            let gap: CGFloat = 2
            let totalGap = gap * CGFloat(max(0, count - 1))
            let barWidth = max(1.5, (size.width - totalGap) / CGFloat(count))
            let midY = size.height / 2
            let maxBarHeight = size.height - 6

            // Center reference hairline
            var axis = Path()
            axis.move(to: CGPoint(x: 0, y: midY))
            axis.addLine(to: CGPoint(x: size.width, y: midY))
            context.stroke(axis, with: .color(.primary.opacity(0.06)), lineWidth: 0.5)

            for (index, rawValue) in bars.enumerated() {
                let value = min(1.0, max(0.08, rawValue))
                let fraction = Double(index) / Double(max(1, count - 1))
                let isPlayed = isActive && progress > 0 && fraction <= progress

                let x = CGFloat(index) * (barWidth + gap)
                let h = max(3, maxBarHeight * CGFloat(value))
                let rect = CGRect(x: x, y: midY - h / 2, width: barWidth, height: h)
                let path = Path(roundedRect: rect, cornerRadius: barWidth / 2)

                let fillColor: Color
                if isPlayed {
                    fillColor = TapeNoteTheme.vermilion
                } else if isActive {
                    fillColor = .primary.opacity(0.28)
                } else {
                    fillColor = .primary.opacity(0.19)
                }
                context.fill(path, with: .color(fillColor))
            }

            // Subtle chapter marker ticks along top rail
            if duration > 0 && !markers.isEmpty {
                for marker in markers {
                    let frac = min(1, max(0, marker.timestamp / duration))
                    let x = size.width * CGFloat(frac)
                    let dot = Path(ellipseIn: CGRect(x: x - 1.5, y: 0.5, width: 3, height: 3))
                    context.fill(dot, with: .color(TapeNoteTheme.amber.opacity(0.85)))
                }
            }

            // Active playhead hairline
            if isActive && progress > 0 {
                let x = min(max(1, size.width * CGFloat(progress)), size.width - 1)
                var needle = Path()
                needle.move(to: CGPoint(x: x, y: 0))
                needle.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(needle, with: .color(TapeNoteTheme.vermilion), lineWidth: 1.5)
            }
        }
        .frame(height: 30)
        .accessibilityHidden(true)
    }
}

// MARK: - Detail View Interactive Precision Waveform Scrubber

struct InteractiveWaveformView: View {
    let samples: [Double]
    let duration: TimeInterval
    let currentTime: TimeInterval
    let markers: [ChapterMarker]
    let onSeek: (TimeInterval) -> Void

    @State private var isDragging = false
    @State private var lastCrossedMarkerID: UUID? = nil
    @State private var markerHapticTrigger: Int = 0
    @State private var dragStartTrigger: Int = 0

    private var progress: Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, currentTime / duration))
    }

    private var rulerInterval: TimeInterval {
        if duration <= 90 { return 15 }
        if duration <= 240 { return 30 }
        if duration <= 600 { return 60 }
        return 120
    }

    private var rulerTicks: [TimeInterval] {
        guard duration > 0 else { return [0] }
        let step = rulerInterval
        var ticks: [TimeInterval] = []
        var t: TimeInterval = 0
        while t < duration - (step * 0.35) {
            ticks.append(t)
            t += step
        }
        ticks.append(duration)
        return ticks
    }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { proxy in
                let width = max(1, proxy.size.width)
                let playheadX = min(max(2, width * CGFloat(progress)), width - 2)

                ZStack(alignment: .topLeading) {
                    Canvas { context, size in
                        let barCount = max(1, samples.count)
                        let gap: CGFloat = 2
                        let totalGap = gap * CGFloat(max(0, barCount - 1))
                        let barWidth = max(1.5, (size.width - totalGap) / CGFloat(barCount))
                        let waveTop: CGFloat = 18
                        let waveBottom: CGFloat = size.height - 6
                        let waveHeight = max(12, waveBottom - waveTop)
                        let midY = waveTop + waveHeight / 2

                        // Subtle vertical time-grid hairlines
                        for tick in rulerTicks where tick > 0 && tick < duration {
                            let x = size.width * CGFloat(tick / duration)
                            var grid = Path()
                            grid.move(to: CGPoint(x: x, y: waveTop))
                            grid.addLine(to: CGPoint(x: x, y: waveBottom))
                            context.stroke(grid, with: .color(.primary.opacity(0.055)), lineWidth: 0.75)
                        }

                        // Horizontal center axis
                        var axis = Path()
                        axis.move(to: CGPoint(x: 0, y: midY))
                        axis.addLine(to: CGPoint(x: size.width, y: midY))
                        context.stroke(axis, with: .color(.primary.opacity(0.09)), lineWidth: 0.75)

                        // Waveform bars
                        for (index, rawValue) in samples.enumerated() {
                            let value = min(1.0, max(0.08, rawValue))
                            let fraction = Double(index) / Double(max(1, barCount - 1))
                            let isPlayed = fraction <= progress && progress > 0

                            let x = CGFloat(index) * (barWidth + gap)
                            let h = max(5, (waveHeight - 8) * CGFloat(value))
                            let rect = CGRect(x: x, y: midY - h / 2, width: barWidth, height: h)
                            let path = Path(roundedRect: rect, cornerRadius: barWidth / 2)

                            let color: Color = isPlayed
                                ? TapeNoteTheme.vermilion
                                : .primary.opacity(0.20)
                            context.fill(path, with: .color(color))
                        }

                        // Chapter marker pins
                        if duration > 0 {
                            for marker in markers {
                                let frac = min(1, max(0, marker.timestamp / duration))
                                let x = size.width * CGFloat(frac)
                                let isNear = abs(marker.timestamp - currentTime) < 2.0

                                var stem = Path()
                                stem.move(to: CGPoint(x: x, y: 12))
                                stem.addLine(to: CGPoint(x: x, y: waveBottom))
                                context.stroke(
                                    stem,
                                    with: .color(TapeNoteTheme.amber.opacity(isNear ? 0.95 : 0.45)),
                                    style: StrokeStyle(lineWidth: isNear ? 1.5 : 1, dash: isNear ? [] : [2.5, 2.5])
                                )

                                // Diamond pip at top rail
                                let r: CGFloat = isNear ? 4.5 : 3.5
                                var diamond = Path()
                                diamond.move(to: CGPoint(x: x, y: 8 - r))
                                diamond.addLine(to: CGPoint(x: x + r, y: 8))
                                diamond.addLine(to: CGPoint(x: x, y: 8 + r))
                                diamond.addLine(to: CGPoint(x: x - r, y: 8))
                                diamond.closeSubpath()
                                context.fill(diamond, with: .color(TapeNoteTheme.amber))
                            }
                        }

                        // Precision vermilion playhead needle
                        var needle = Path()
                        needle.move(to: CGPoint(x: playheadX, y: 8))
                        needle.addLine(to: CGPoint(x: playheadX, y: size.height))
                        context.stroke(needle, with: .color(TapeNoteTheme.vermilion), lineWidth: isDragging ? 2.5 : 2)

                        // Playhead cap
                        let capRadius: CGFloat = isDragging ? 5.5 : 4.0
                        let capRect = CGRect(
                            x: playheadX - capRadius,
                            y: 8 - capRadius,
                            width: capRadius * 2,
                            height: capRadius * 2
                        )
                        context.fill(Path(ellipseIn: capRect), with: .color(TapeNoteTheme.vermilion))
                    }

                    // Live floating timecode loupe while scrubbing
                    if isDragging {
                        Text(TimecodeFormatter.formatPrecise(currentTime))
                            .font(.caption2.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(TapeNoteTheme.vermilion, in: Capsule())
                            .position(
                                x: min(max(34, playheadX), width - 34),
                                y: -12
                            )
                            .transition(.opacity.combined(with: .scale(scale: 0.9)))
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if !isDragging {
                                withAnimation(.spring(duration: 0.2)) {
                                    isDragging = true
                                }
                                dragStartTrigger += 1
                            }
                            let fraction = min(1, max(0, Double(value.location.x / width)))
                            let target = fraction * duration
                            checkMarkerCross(at: target)
                            onSeek(target)
                        }
                        .onEnded { value in
                            let fraction = min(1, max(0, Double(value.location.x / width)))
                            onSeek(fraction * duration)
                            withAnimation(.easeOut(duration: 0.18)) {
                                isDragging = false
                            }
                            lastCrossedMarkerID = nil
                        }
                )
            }
            .frame(height: 124)

            // Precision time ruler labels
            HStack {
                ForEach(Array(rulerTicks.enumerated()), id: \.offset) { idx, tick in
                    Text(TimecodeFormatter.formatCompact(tick))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.tertiary)
                    if idx < rulerTicks.count - 1 {
                        Spacer()
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: dragStartTrigger)
        .sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: markerHapticTrigger)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Waveform scrubber")
        .accessibilityValue("\(TimecodeFormatter.formatPrecise(currentTime)) of \(TimecodeFormatter.formatPrecise(duration))")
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

    private func checkMarkerCross(at time: TimeInterval) {
        let tolerance = max(1.0, duration * 0.015)
        if let hit = markers.first(where: { abs($0.timestamp - time) <= tolerance }) {
            if lastCrossedMarkerID != hit.id {
                lastCrossedMarkerID = hit.id
                markerHapticTrigger += 1
            }
        } else {
            lastCrossedMarkerID = nil
        }
    }
}

// MARK: - Direct-Manipulation Trim Waveform Scrubber

struct InteractiveTrimWaveformView: View {
    let samples: [Double]
    let duration: TimeInterval
    let markers: [ChapterMarker]
    @Binding var trimStart: TimeInterval
    @Binding var trimEnd: TimeInterval

    @State private var activeHandle: TrimHandle? = nil
    @State private var boundaryHaptic: Int = 0

    private enum TrimHandle {
        case start
        case end
    }

    private let handleWidth: CGFloat = 14

    var body: some View {
        GeometryReader { proxy in
            let totalWidth = max(1, proxy.size.width)
            let trackWidth = max(1, totalWidth - handleWidth * 2)
            let height = proxy.size.height

            let startFrac = duration > 0 ? min(1, max(0, trimStart / duration)) : 0
            let endFrac = duration > 0 ? min(1, max(startFrac, trimEnd / duration)) : 1
            let startX = handleWidth + trackWidth * CGFloat(startFrac)
            let endX = handleWidth + trackWidth * CGFloat(endFrac)

            ZStack(alignment: .leading) {
                // Waveform & marker preview canvas
                Canvas { context, size in
                    let barCount = max(1, samples.count)
                    let gap: CGFloat = 2
                    let innerWidth = max(1, size.width - handleWidth * 2)
                    let barWidth = max(1.5, (innerWidth - gap * CGFloat(max(0, barCount - 1))) / CGFloat(barCount))
                    let midY = size.height / 2
                    let maxBarHeight = size.height - 22

                    for (index, rawValue) in samples.enumerated() {
                        let value = min(1, max(0.08, rawValue))
                        let frac = Double(index) / Double(max(1, barCount - 1))
                        let inside = frac >= startFrac && frac <= endFrac
                        let x = handleWidth + CGFloat(index) * (barWidth + gap)
                        let h = max(4, maxBarHeight * CGFloat(value))
                        let rect = CGRect(x: x, y: midY - h / 2, width: barWidth, height: h)
                        let path = Path(roundedRect: rect, cornerRadius: barWidth / 2)

                        context.fill(
                            path,
                            with: .color(inside ? .primary.opacity(0.82) : .primary.opacity(0.14))
                        )
                    }

                    // Show surviving vs dropped chapter markers
                    if duration > 0 {
                        for marker in markers {
                            let frac = min(1, max(0, marker.timestamp / duration))
                            let surviving = marker.timestamp >= trimStart && marker.timestamp <= trimEnd
                            let x = handleWidth + innerWidth * CGFloat(frac)
                            let dot = Path(ellipseIn: CGRect(x: x - 3, y: 5, width: 6, height: 6))
                            context.fill(
                                dot,
                                with: .color(surviving ? TapeNoteTheme.amber : .secondary.opacity(0.28))
                            )
                        }
                    }
                }

                // Dimmed excluded regions
                if startX > handleWidth {
                    Rectangle()
                        .fill(Color.black.opacity(0.08))
                        .frame(width: startX - handleWidth, height: height - 4)
                        .offset(x: handleWidth)
                        .allowsHitTesting(false)
                }

                if endX < totalWidth - handleWidth {
                    Rectangle()
                        .fill(Color.black.opacity(0.08))
                        .frame(width: (totalWidth - handleWidth) - endX, height: height - 4)
                        .offset(x: endX)
                        .allowsHitTesting(false)
                }

                // Top & bottom selection rails
                VStack {
                    Rectangle()
                        .fill(TapeNoteTheme.vermilion)
                        .frame(height: 2.5)
                    Spacer()
                    Rectangle()
                        .fill(TapeNoteTheme.vermilion)
                        .frame(height: 2.5)
                }
                .frame(width: max(2, endX - startX), height: height)
                .offset(x: startX)
                .allowsHitTesting(false)

                // Left (Start) Handle
                trimBracketHandle(isStart: true, isActive: activeHandle == .start, height: height)
                    .position(x: startX - handleWidth / 2, y: height / 2)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if activeHandle == nil {
                                    activeHandle = .start
                                    boundaryHaptic += 1
                                }
                                let rawX = value.location.x - handleWidth / 2
                                let frac = min(1, max(0, Double(rawX / trackWidth)))
                                let proposed = frac * duration
                                trimStart = min(max(0, proposed), max(0, trimEnd - 1.0))
                            }
                            .onEnded { _ in
                                activeHandle = nil
                            }
                    )

                // Right (End) Handle
                trimBracketHandle(isStart: false, isActive: activeHandle == .end, height: height)
                    .position(x: endX + handleWidth / 2, y: height / 2)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if activeHandle == nil {
                                    activeHandle = .end
                                    boundaryHaptic += 1
                                }
                                let rawX = value.location.x - handleWidth * 1.5
                                let frac = min(1, max(0, Double(rawX / trackWidth)))
                                let proposed = frac * duration
                                trimEnd = max(min(duration, proposed), min(duration, trimStart + 1.0))
                            }
                            .onEnded { _ in
                                activeHandle = nil
                            }
                    )
            }
        }
        .frame(height: 92)
        .sensoryFeedback(.selection, trigger: boundaryHaptic)
    }

    private func trimBracketHandle(isStart: Bool, isActive: Bool, height: CGFloat) -> some View {
        ZStack {
            UnevenRoundedRectangle(
                topLeadingRadius: isStart ? 6 : 0,
                bottomLeadingRadius: isStart ? 6 : 0,
                bottomTrailingRadius: isStart ? 0 : 6,
                topTrailingRadius: isStart ? 0 : 6,
                style: .continuous
            )
            .fill(TapeNoteTheme.vermilion)
            .frame(width: handleWidth, height: height)

            RoundedRectangle(cornerRadius: 1)
                .fill(Color.white.opacity(isActive ? 1.0 : 0.85))
                .frame(width: 2.5, height: 22)
        }
        .frame(width: 34, height: height)
        .contentShape(Rectangle())
        .accessibilityLabel(isStart ? "Trim start handle" : "Trim end handle")
        .accessibilityValue(TimecodeFormatter.formatPrecise(isStart ? trimStart : trimEnd))
    }
}

// MARK: - Live Acoustic Meter & Scrolling Tape Canvas

struct LiveMeterCanvasView: View {
    let meterLevels: [Double]
    let capturedSamples: [Double]
    let isRecording: Bool

    var body: some View {
        VStack(spacing: 12) {
            // Scrolling live tape waveform strip
            Canvas { context, size in
                let midY = size.height / 2

                // Subtle calibration grid
                var centerLine = Path()
                centerLine.move(to: CGPoint(x: 0, y: midY))
                centerLine.addLine(to: CGPoint(x: size.width, y: midY))
                context.stroke(centerLine, with: .color(.white.opacity(0.10)), lineWidth: 0.75)

                let slotCount = 72
                let gap: CGFloat = 2
                let barWidth = max(1.5, (size.width - gap * CGFloat(slotCount - 1)) / CGFloat(slotCount))
                let visible = capturedSamples.suffix(slotCount)
                let startSlot = slotCount - visible.count

                for (offset, rawLevel) in visible.enumerated() {
                    let slot = startSlot + offset
                    let x = CGFloat(slot) * (barWidth + gap)
                    let amp = min(1.0, max(0.06, rawLevel))
                    let h = max(3, (size.height - 10) * CGFloat(amp))
                    let rect = CGRect(x: x, y: midY - h / 2, width: barWidth, height: h)
                    let isNewest = offset >= visible.count - 4
                    let barColor: Color = isNewest && isRecording
                        ? TapeNoteTheme.vermilion
                        : Color.white.opacity(0.75)
                    context.fill(Path(roundedRect: rect, cornerRadius: barWidth / 2), with: .color(barColor))
                }

                // Live write head at right edge
                let headX = size.width - 1
                var head = Path()
                head.move(to: CGPoint(x: headX, y: 2))
                head.addLine(to: CGPoint(x: headX, y: size.height - 2))
                context.stroke(
                    head,
                    with: .color(isRecording ? TapeNoteTheme.vermilion : .white.opacity(0.35)),
                    lineWidth: 1.5
                )
            }
            .frame(height: 54)

            // Horizontal calibrated stereo L/R peak meters matching the dBFS scale
            Canvas { context, size in
                let segments = 28
                let gap: CGFloat = 2
                let segWidth = max(2, (size.width - gap * CGFloat(segments - 1)) / CGFloat(segments))
                let channelHeight: CGFloat = 7
                let channelGap: CGFloat = 4
                let totalHeight = channelHeight * 2 + channelGap
                let startY = (size.height - totalHeight) / 2

                let leftHalf = meterLevels.prefix(meterLevels.count / 2)
                let rightHalf = meterLevels.suffix(meterLevels.count / 2)
                let leftLevel = isRecording ? min(1, max(0.05, (leftHalf.max() ?? 0.08))) : 0.04
                let rightLevel = isRecording ? min(1, max(0.05, (rightHalf.max() ?? 0.08))) : 0.04
                let levels = [leftLevel, rightLevel]

                for (ch, level) in levels.enumerated() {
                    let y = startY + CGFloat(ch) * (channelHeight + channelGap)
                    let litCount = Int((level * Double(segments)).rounded(.up))

                    for seg in 0..<segments {
                        let x = CGFloat(seg) * (segWidth + gap)
                        let rect = CGRect(x: x, y: y, width: segWidth, height: channelHeight)
                        let path = Path(roundedRect: rect, cornerRadius: 1.5)

                        if seg < litCount {
                            let ratio = Double(seg) / Double(segments - 1)
                            let color: Color
                            if ratio >= 0.85 {
                                color = TapeNoteTheme.vermilion
                            } else if ratio >= 0.65 {
                                color = TapeNoteTheme.meterCaution
                            } else {
                                color = TapeNoteTheme.meterNominal
                            }
                            context.fill(path, with: .color(color))
                        } else {
                            context.fill(path, with: .color(.white.opacity(0.09)))
                        }
                    }
                }
            }
            .frame(height: 22)

            // Calibrated dBFS reference scale aligned directly under the L/R peak meters
            HStack {
                Text("-48")
                Spacer()
                Text("-24")
                Spacer()
                Text("-12")
                Spacer()
                Text("-6")
                Spacer()
                Text("0 dBFS")
            }
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundStyle(.white.opacity(0.48))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(TapeNoteTheme.meterFaceplate, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        )
    }
}
