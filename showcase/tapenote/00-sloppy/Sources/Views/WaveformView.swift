import SwiftUI

struct MiniWaveformView: View {
    let samples: [Double]
    let progress: Double
    let accentGradient: LinearGradient

    private var displaySamples: [Double] {
        guard !samples.isEmpty else { return Array(repeating: 0.2, count: 36) }
        let targetCount = 44
        if samples.count <= targetCount {
            return samples
        }
        let strideStep = Double(samples.count) / Double(targetCount)
        return (0..<targetCount).map { idx in
            let sampleIndex = min(samples.count - 1, Int(Double(idx) * strideStep))
            return samples[sampleIndex]
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let bars = displaySamples
            let spacing: CGFloat = 2
            let totalSpacing = spacing * CGFloat(max(0, bars.count - 1))
            let barWidth = max(2, (proxy.size.width - totalSpacing) / CGFloat(max(1, bars.count)))

            HStack(alignment: .center, spacing: spacing) {
                ForEach(Array(bars.enumerated()), id: \.offset) { index, value in
                    let fraction = Double(index) / Double(max(1, bars.count - 1))
                    let isPlayed = fraction <= progress && progress > 0
                    Capsule()
                        .fill(isPlayed ? AnyShapeStyle(accentGradient) : AnyShapeStyle(Color.primary.opacity(0.18)))
                        .frame(
                            width: barWidth,
                            height: max(4, proxy.size.height * CGFloat(min(1, max(0.08, value))))
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .frame(height: 34)
    }
}

struct InteractiveWaveformView: View {
    let samples: [Double]
    let duration: TimeInterval
    let currentTime: TimeInterval
    let markers: [ChapterMarker]
    let accentGradient: LinearGradient
    let accentColor: Color
    let onSeek: (TimeInterval) -> Void

    @State private var isDragging = false

    private var progress: Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, currentTime / duration))
    }

    var body: some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width)
            let height = proxy.size.height
            let barCount = max(1, samples.count)
            let spacing: CGFloat = 2
            let totalSpacing = spacing * CGFloat(max(0, barCount - 1))
            let barWidth = max(2, (width - totalSpacing) / CGFloat(barCount))
            let playheadX = width * CGFloat(progress)

            ZStack(alignment: .leading) {
                HStack(alignment: .center, spacing: spacing) {
                    ForEach(Array(samples.enumerated()), id: \.offset) { index, value in
                        let barFraction = Double(index) / Double(max(1, barCount - 1))
                        let isPlayed = barFraction <= progress
                        Capsule()
                            .fill(
                                isPlayed
                                    ? AnyShapeStyle(accentGradient)
                                    : AnyShapeStyle(Color.primary.opacity(0.16))
                            )
                            .frame(
                                width: barWidth,
                                height: max(8, (height - 24) * CGFloat(min(1, max(0.08, value))))
                            )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

                // Chapter marker pins along waveform
                ForEach(markers) { marker in
                    let markerFraction = duration > 0 ? min(1, max(0, marker.timestamp / duration)) : 0
                    let xPos = width * CGFloat(markerFraction)
                    VStack(spacing: 2) {
                        Circle()
                            .fill(Color.orange)
                            .frame(width: 8, height: 8)
                            .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                        Rectangle()
                            .fill(Color.orange.opacity(0.75))
                            .frame(width: 1.5, height: height - 16)
                    }
                    .position(x: xPos, y: height / 2)
                }

                // Playhead needle
                ZStack {
                    Rectangle()
                        .fill(accentColor)
                        .frame(width: 2.5, height: height)
                    Circle()
                        .fill(accentColor)
                        .frame(width: isDragging ? 14 : 10, height: isDragging ? 14 : 10)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        .shadow(color: accentColor.opacity(0.5), radius: 4)
                        .offset(y: -(height / 2) + 5)
                }
                .position(x: min(max(4, playheadX), width - 4), y: height / 2)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        isDragging = true
                        let fraction = min(1, max(0, Double(value.location.x / width)))
                        onSeek(fraction * duration)
                    }
                    .onEnded { value in
                        let fraction = min(1, max(0, Double(value.location.x / width)))
                        onSeek(fraction * duration)
                        isDragging = false
                    }
            )
        }
        .frame(height: 112)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Waveform scrubber")
        .accessibilityValue("\(TimecodeFormatter.formatPrecise(currentTime)) of \(TimecodeFormatter.formatPrecise(duration))")
    }
}

struct TrimWaveformPreview: View {
    let samples: [Double]
    let duration: TimeInterval
    let trimStart: TimeInterval
    let trimEnd: TimeInterval
    let accentGradient: LinearGradient

    var body: some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width)
            let height = proxy.size.height
            let startFrac = duration > 0 ? min(1, max(0, trimStart / duration)) : 0
            let endFrac = duration > 0 ? min(1, max(startFrac, trimEnd / duration)) : 1
            let startX = width * CGFloat(startFrac)
            let endX = width * CGFloat(endFrac)
            let barCount = max(1, samples.count)
            let spacing: CGFloat = 2
            let barWidth = max(2, (width - spacing * CGFloat(max(0, barCount - 1))) / CGFloat(barCount))

            ZStack(alignment: .leading) {
                HStack(alignment: .center, spacing: spacing) {
                    ForEach(Array(samples.enumerated()), id: \.offset) { index, value in
                        let frac = Double(index) / Double(max(1, barCount - 1))
                        let inside = frac >= startFrac && frac <= endFrac
                        Capsule()
                            .fill(
                                inside
                                    ? AnyShapeStyle(accentGradient)
                                    : AnyShapeStyle(Color.secondary.opacity(0.22))
                            )
                            .frame(
                                width: barWidth,
                                height: max(6, (height - 14) * CGFloat(min(1, max(0.08, value))))
                            )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.indigo.opacity(0.10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.indigo, lineWidth: 2)
                    )
                    .frame(width: max(8, endX - startX), height: height)
                    .offset(x: startX)
            }
        }
        .frame(height: 82)
    }
}
