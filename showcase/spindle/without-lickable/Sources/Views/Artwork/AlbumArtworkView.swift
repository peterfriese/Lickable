import SwiftUI

struct AlbumArtworkView: View {
    let title: String
    let artist: String
    let year: Int
    let label: String
    let spec: ArtworkSpec
    var cornerRadius: CGFloat = 10

    init(record: VinylRecord, cornerRadius: CGFloat = 10) {
        self.title = record.title
        self.artist = record.artist
        self.year = record.year
        self.label = record.label
        self.spec = record.artwork
        self.cornerRadius = cornerRadius
    }

    init(
        title: String,
        artist: String,
        year: Int,
        label: String,
        spec: ArtworkSpec,
        cornerRadius: CGFloat = 10
    ) {
        self.title = title
        self.artist = artist
        self.year = year
        self.label = label
        self.spec = spec
        self.cornerRadius = cornerRadius
    }

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let showTypography = side >= 105
            let showFineMetadata = side >= 150

            ZStack {
                spec.backgroundColor

                motifLayer(side: side)

                if showTypography {
                    sleeveTypography(side: side, showFineMetadata: showFineMetadata)
                }

                // Subtle archival sleeve ringwear & edge highlight
                sleeveTextureOverlay(side: side)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(.rect(cornerRadius: cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius)
                .strokeBorder(.primary.opacity(0.12), lineWidth: 0.75)
        }
    }

    // MARK: - Geometric Motifs

    @ViewBuilder
    private func motifLayer(side: CGFloat) -> some View {
        switch spec.motif {
        case .blueNoteSplit:
            // Reid Miles / Blue Note modernist color block & stark vertical offset
            ZStack {
                HStack(spacing: 0) {
                    Rectangle()
                        .fill(spec.primaryColor)
                        .frame(width: side * 0.42)
                    Spacer(minLength: 0)
                }
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(spec.secondaryColor.opacity(0.28))
                            .frame(width: side * 0.58, height: side * 0.52)
                    }
                }
                Circle()
                    .fill(spec.secondaryColor)
                    .frame(width: side * 0.36, height: side * 0.36)
                    .offset(x: side * 0.12, y: side * 0.14)
                Circle()
                    .strokeBorder(spec.inkColor.opacity(0.55), lineWidth: max(1, side * 0.012))
                    .frame(width: side * 0.52, height: side * 0.52)
                    .offset(x: side * 0.12, y: side * 0.14)
            }

        case .airportGrid:
            // Swiss ambient minimalism: architectural grid & harmonic nodes
            Canvas { context, size in
                let step = size.width / 6.0
                var gridPath = Path()
                for i in 1..<6 {
                    let pos = CGFloat(i) * step
                    gridPath.move(to: CGPoint(x: pos, y: 0))
                    gridPath.addLine(to: CGPoint(x: pos, y: size.height))
                    gridPath.move(to: CGPoint(x: 0, y: pos))
                    gridPath.addLine(to: CGPoint(x: size.width, y: pos))
                }
                context.stroke(gridPath, with: .color(spec.inkColor.opacity(0.10)), lineWidth: max(0.6, size.width * 0.004))

                // Minimalist floating frequency bars
                let barRects: [CGRect] = [
                    CGRect(x: step * 1, y: step * 2.2, width: step * 2.4, height: step * 0.55),
                    CGRect(x: step * 2.2, y: step * 3.1, width: step * 2.8, height: step * 0.55),
                    CGRect(x: step * 1.6, y: step * 4.0, width: step * 1.9, height: step * 0.55)
                ]
                for (index, rect) in barRects.enumerated() {
                    let fill = index == 1 ? spec.primaryColor : spec.secondaryColor
                    context.fill(Path(roundedRect: rect, cornerRadius: rect.height * 0.15), with: .color(fill.opacity(index == 1 ? 0.92 : 0.72)))
                }

                // Terminal node circle
                let dotSize = step * 0.42
                let dotRect = CGRect(x: step * 4.79, y: step * 1.79, width: dotSize, height: dotSize)
                context.fill(Path(ellipseIn: dotRect), with: .color(spec.primaryColor))
            }

        case .spectrumBands:
            // Diagonal / tiered warm spectrum ribbons
            Canvas { context, size in
                let palette: [Color] = [
                    spec.primaryColor,
                    spec.secondaryColor,
                    Color(hex: "#3DA87B"),
                    Color(hex: "#3A7BD5"),
                    spec.primaryColor.opacity(0.75)
                ]
                let bandHeight = size.height * 0.072
                let startY = size.height * 0.42
                for (idx, color) in palette.enumerated() {
                    let inset = CGFloat(idx) * size.width * 0.045
                    let y = startY + CGFloat(idx) * (bandHeight + size.height * 0.022)
                    let rect = CGRect(x: inset, y: y, width: size.width - inset * 1.4, height: bandHeight)
                    context.fill(Path(rect), with: .color(color))
                }

                // Subtle vertical slash mark
                var slash = Path()
                slash.move(to: CGPoint(x: size.width * 0.72, y: 0))
                slash.addLine(to: CGPoint(x: size.width * 0.88, y: 0))
                slash.addLine(to: CGPoint(x: size.width * 0.56, y: size.height))
                slash.addLine(to: CGPoint(x: size.width * 0.40, y: size.height))
                slash.closeSubpath()
                context.fill(slash, with: .color(spec.inkColor.opacity(0.06)))
            }

        case .monolithArcs:
            // Impulse-style dramatic concentric arcs & monumental bar
            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.78, y: size.height * 0.66)
                for i in 1...5 {
                    let radius = size.width * (0.14 * CGFloat(i))
                    let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                    let color = i % 2 == 0 ? spec.secondaryColor : spec.primaryColor
                    let width = max(1.2, size.width * (i == 2 ? 0.055 : 0.024))
                    context.stroke(Path(ellipseIn: rect), with: .color(color.opacity(0.88)), lineWidth: width)
                }
                let spine = CGRect(x: 0, y: 0, width: size.width * 0.11, height: size.height)
                context.fill(Path(spine), with: .color(spec.primaryColor))
            }

        case .circuitGlyph:
            // Minimalist electronic emblem & precision concentric rings
            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.56)
                let outerRadius = size.width * 0.32
                let outerRect = CGRect(x: center.x - outerRadius, y: center.y - outerRadius, width: outerRadius * 2, height: outerRadius * 2)
                context.stroke(Path(ellipseIn: outerRect), with: .color(spec.primaryColor), lineWidth: max(1.5, size.width * 0.036))

                let midRadius = size.width * 0.21
                let midRect = CGRect(x: center.x - midRadius, y: center.y - midRadius, width: midRadius * 2, height: midRadius * 2)
                context.stroke(Path(ellipseIn: midRect), with: .color(spec.secondaryColor), lineWidth: max(1, size.width * 0.018))

                // Angular geometric A-chevron emblem inside the ring
                var chevron = Path()
                chevron.move(to: CGPoint(x: center.x - outerRadius * 0.45, y: center.y + outerRadius * 0.48))
                chevron.addLine(to: CGPoint(x: center.x, y: center.y - outerRadius * 0.52))
                chevron.addLine(to: CGPoint(x: center.x + outerRadius * 0.45, y: center.y + outerRadius * 0.48))
                context.stroke(
                    chevron,
                    with: .color(spec.primaryColor),
                    style: StrokeStyle(lineWidth: max(1.5, size.width * 0.032), lineCap: .round, lineJoin: .round)
                )

                var crossbar = Path()
                crossbar.move(to: CGPoint(x: center.x - outerRadius * 0.24, y: center.y + outerRadius * 0.10))
                crossbar.addLine(to: CGPoint(x: center.x + outerRadius * 0.28, y: center.y + outerRadius * 0.10))
                context.stroke(crossbar, with: .color(spec.inkColor.opacity(0.85)), lineWidth: max(1, size.width * 0.02))
            }

        case .ivoryArch:
            // Classic archival framed arch with hairline gold rule
            Canvas { context, size in
                let pad = size.width * 0.10
                let frameRect = CGRect(x: pad, y: pad, width: size.width - pad * 2, height: size.height - pad * 2)
                context.stroke(Path(frameRect), with: .color(spec.secondaryColor.opacity(0.75)), lineWidth: max(1, size.width * 0.01))

                let archW = size.width * 0.42
                let archH = size.height * 0.48
                let archX = (size.width - archW) * 0.5
                let archY = size.height * 0.36
                var arch = Path()
                arch.move(to: CGPoint(x: archX, y: archY + archH))
                arch.addLine(to: CGPoint(x: archX, y: archY + archW * 0.5))
                arch.addArc(
                    center: CGPoint(x: archX + archW * 0.5, y: archY + archW * 0.5),
                    radius: archW * 0.5,
                    startAngle: .degrees(180),
                    endAngle: .degrees(0),
                    clockwise: false
                )
                arch.addLine(to: CGPoint(x: archX + archW, y: archY + archH))
                arch.closeSubpath()
                context.fill(arch, with: .color(spec.primaryColor))

                let orbR = archW * 0.18
                let orbRect = CGRect(
                    x: size.width * 0.5 - orbR,
                    y: archY + archW * 0.5 - orbR,
                    width: orbR * 2,
                    height: orbR * 2
                )
                context.fill(Path(ellipseIn: orbRect), with: .color(spec.secondaryColor))
            }

        case .pacificWave:
            // Mid-century Pacific Jazz cool-blue horizon stripes + warm sun disc
            Canvas { context, size in
                let sunRadius = size.width * 0.22
                let sunCenter = CGPoint(x: size.width * 0.70, y: size.height * 0.44)
                let sunRect = CGRect(x: sunCenter.x - sunRadius, y: sunCenter.y - sunRadius, width: sunRadius * 2, height: sunRadius * 2)
                context.fill(Path(ellipseIn: sunRect), with: .color(spec.secondaryColor))

                let stripeCount = 6
                let baseY = size.height * 0.54
                for i in 0..<stripeCount {
                    let h = size.height * (0.025 + CGFloat(i) * 0.008)
                    let y = baseY + CGFloat(i) * (size.height * 0.072)
                    let rect = CGRect(x: 0, y: y, width: size.width, height: h)
                    context.fill(Path(rect), with: .color(spec.primaryColor.opacity(0.9 - Double(i) * 0.09)))
                }
            }

        case .nocturneLines:
            // Atmospheric monochrome rain-streaked architectural shards
            Canvas { context, size in
                let shardCount = 9
                for i in 0..<shardCount {
                    let x = size.width * (0.08 + CGFloat(i) * 0.105)
                    let heightFactor = 0.28 + CGFloat((i * 37) % 55) / 100.0
                    let y = size.height * (0.14 + CGFloat((i * 19) % 30) / 100.0)
                    let rect = CGRect(x: x, y: y, width: max(1.2, size.width * 0.018), height: size.height * heightFactor)
                    let color = i % 3 == 0 ? spec.primaryColor : spec.secondaryColor
                    context.fill(Path(rect), with: .color(color.opacity(0.85)))
                }

                // Glowing horizon rectangle
                let glowRect = CGRect(x: size.width * 0.14, y: size.height * 0.62, width: size.width * 0.72, height: size.height * 0.16)
                context.fill(Path(glowRect), with: .color(spec.primaryColor.opacity(0.24)))
                context.stroke(Path(glowRect), with: .color(spec.primaryColor.opacity(0.65)), lineWidth: max(0.8, size.width * 0.006))
            }
        }
    }

    // MARK: - Sleeve Typography

    private func sleeveTypography(side: CGFloat, showFineMetadata: Bool) -> some View {
        let padding = side * 0.085
        let titleSize = max(11, side * 0.098)
        let artistSize = max(9, side * 0.056)
        let metaSize = max(7.5, side * 0.042)

        return VStack(alignment: .leading, spacing: side * 0.015) {
            HStack(alignment: .top) {
                Text(artist.uppercased())
                    .font(.system(size: artistSize, weight: .semibold, design: .default))
                    .tracking(1.1)
                    .foregroundStyle(spec.inkColor.opacity(0.85))
                    .lineLimit(1)

                Spacer(minLength: 4)

                if showFineMetadata {
                    Text(spec.catalogCode)
                        .font(.system(size: metaSize, weight: .medium, design: .monospaced))
                        .foregroundStyle(spec.inkColor.opacity(0.62))
                        .lineLimit(1)
                }
            }

            Text(title)
                .font(.system(size: titleSize, weight: .bold, design: titleFontDesign))
                .foregroundStyle(spec.inkColor)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .multilineTextAlignment(.leading)

            Spacer(minLength: 0)

            if showFineMetadata {
                HStack {
                    Text(label.uppercased())
                        .font(.system(size: metaSize, weight: .medium, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(spec.inkColor.opacity(0.65))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(String(year))
                        .font(.system(size: metaSize, weight: .semibold, design: .monospaced))
                        .foregroundStyle(spec.inkColor.opacity(0.65))
                }
            }
        }
        .padding(padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var titleFontDesign: Font.Design {
        switch spec.motif {
        case .ivoryArch, .monolithArcs:
            .serif
        case .airportGrid, .circuitGlyph, .nocturneLines:
            .monospaced
        case .blueNoteSplit, .spectrumBands, .pacificWave:
            .default
        }
    }

    // MARK: - Archival Sleeve Texture

    private func sleeveTextureOverlay(side: CGFloat) -> some View {
        ZStack {
            // Subtle vinyl ringwear impression inside sleeve
            Circle()
                .strokeBorder(spec.inkColor.opacity(0.055), lineWidth: max(1, side * 0.012))
                .padding(side * 0.04)

            // Diagonal paper-stock sheen
            LinearGradient(
                colors: [
                    .white.opacity(0.11),
                    .clear,
                    .black.opacity(0.12)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Grooved Vinyl Disc Visual

struct SpinningVinylDiscView: View {
    let accentColor: Color
    let secondaryColor: Color
    let isSpinning: Bool

    @State private var rotationAngle: Double = 0

    var body: some View {
        ZStack {
            // Black vinyl body
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(hex: "#252528"),
                            Color(hex: "#111113"),
                            Color(hex: "#1D1D21"),
                            Color(hex: "#0D0D0F")
                        ],
                        center: .center,
                        startRadius: 10,
                        endRadius: 140
                    )
                )

            // Subtle vinyl grooves
            ForEach(0..<6, id: \.self) { ring in
                Circle()
                    .strokeBorder(.white.opacity(ring % 2 == 0 ? 0.07 : 0.035), lineWidth: 0.75)
                    .scaleEffect(0.46 + CGFloat(ring) * 0.088)
            }

            // Specular light sheen across grooves
            Circle()
                .fill(
                    AngularGradient(
                        colors: [
                            .clear,
                            .white.opacity(0.10),
                            .clear,
                            .white.opacity(0.08),
                            .clear
                        ],
                        center: .center
                    )
                )

            // Center record label
            Circle()
                .fill(accentColor)
                .scaleEffect(0.36)
                .overlay {
                    Circle()
                        .strokeBorder(secondaryColor.opacity(0.75), lineWidth: 2)
                        .scaleEffect(0.31)
                }

            // Spindle hole
            Circle()
                .fill(Color(.systemBackground))
                .scaleEffect(0.075)
                .overlay {
                    Circle()
                        .strokeBorder(.black.opacity(0.35), lineWidth: 1)
                        .scaleEffect(0.075)
                }
        }
        .aspectRatio(1, contentMode: .fit)
        .rotationEffect(.degrees(rotationAngle))
        .onAppear {
            if isSpinning {
                startSpinning()
            }
        }
        .onChange(of: isSpinning) { _, playing in
            if playing {
                startSpinning()
            } else {
                withAnimation(.easeOut(duration: 0.45)) {
                    rotationAngle = rotationAngle.truncatingRemainder(dividingBy: 360)
                }
            }
        }
    }

    private func startSpinning() {
        withAnimation(.linear(duration: 4.5).repeatForever(autoreverses: false)) {
            rotationAngle += 360
        }
    }
}
