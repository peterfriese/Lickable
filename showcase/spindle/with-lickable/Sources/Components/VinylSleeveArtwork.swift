import SwiftUI

struct SleevePalette: Sendable {
    let background: Color
    let secondary: Color
    let accent: Color
    let highlight: Color
    let ink: Color
    let subtleInk: Color

    static let presets: [SleevePalette] = [
        // 0: Kind of Blue — Midnight cobalt, slate blue, parchment ink
        SleevePalette(
            background: Color(hue: 0.61, saturation: 0.62, brightness: 0.22),
            secondary: Color(hue: 0.59, saturation: 0.52, brightness: 0.36),
            accent: Color(hue: 0.55, saturation: 0.45, brightness: 0.72),
            highlight: Color(hue: 0.11, saturation: 0.32, brightness: 0.90),
            ink: Color(white: 0.96),
            subtleInk: Color(white: 0.80)
        ),
        // 1: Music for Airports — Architectural alabaster, runway slate, pale sky
        SleevePalette(
            background: Color(hue: 0.58, saturation: 0.08, brightness: 0.93),
            secondary: Color(hue: 0.57, saturation: 0.14, brightness: 0.81),
            accent: Color(hue: 0.57, saturation: 0.36, brightness: 0.48),
            highlight: Color(hue: 0.12, saturation: 0.25, brightness: 0.72),
            ink: Color(white: 0.12),
            subtleInk: Color(white: 0.34)
        ),
        // 2: In Rainbows — Deep obsidian with warm vermilion, ochre, and teal bands
        SleevePalette(
            background: Color(white: 0.09),
            secondary: Color(hue: 0.04, saturation: 0.82, brightness: 0.86),
            accent: Color(hue: 0.11, saturation: 0.88, brightness: 0.92),
            highlight: Color(hue: 0.52, saturation: 0.72, brightness: 0.72),
            ink: Color(white: 0.96),
            subtleInk: Color(white: 0.78)
        ),
        // 3: A Love Supreme — Classic Impulse! charcoal & burnt tangerine
        SleevePalette(
            background: Color(white: 0.11),
            secondary: Color(hue: 0.06, saturation: 0.86, brightness: 0.84),
            accent: Color(hue: 0.09, saturation: 0.72, brightness: 0.94),
            highlight: Color(white: 0.24),
            ink: Color(white: 0.97),
            subtleInk: Color(hue: 0.08, saturation: 0.35, brightness: 0.88)
        ),
        // 4: Selected Ambient Works 85–92 — Brushed pearl, graphite, cool steel
        SleevePalette(
            background: Color(hue: 0.56, saturation: 0.04, brightness: 0.90),
            secondary: Color(white: 0.13),
            accent: Color(hue: 0.54, saturation: 0.20, brightness: 0.44),
            highlight: Color(white: 0.78),
            ink: Color(white: 0.10),
            subtleInk: Color(white: 0.35)
        ),
        // 5: Rumours — Warm ivory linen, espresso ink, antique gold
        SleevePalette(
            background: Color(hue: 0.10, saturation: 0.18, brightness: 0.92),
            secondary: Color(hue: 0.08, saturation: 0.34, brightness: 0.24),
            accent: Color(hue: 0.10, saturation: 0.58, brightness: 0.62),
            highlight: Color(hue: 0.10, saturation: 0.24, brightness: 0.82),
            ink: Color(hue: 0.08, saturation: 0.36, brightness: 0.18),
            subtleInk: Color(hue: 0.08, saturation: 0.24, brightness: 0.40)
        ),
        // 6: Chet Baker Sings — Coastal Pacific cerulean, sun-baked terracotta, cream
        SleevePalette(
            background: Color(hue: 0.56, saturation: 0.58, brightness: 0.38),
            secondary: Color(hue: 0.04, saturation: 0.66, brightness: 0.78),
            accent: Color(hue: 0.11, saturation: 0.38, brightness: 0.94),
            highlight: Color(hue: 0.55, saturation: 0.42, brightness: 0.58),
            ink: Color(white: 0.97),
            subtleInk: Color(hue: 0.11, saturation: 0.20, brightness: 0.90)
        ),
        // 7: Untrue — London rain obsidian, fog slate, dim sodium amber
        SleevePalette(
            background: Color(hue: 0.62, saturation: 0.16, brightness: 0.12),
            secondary: Color(hue: 0.60, saturation: 0.12, brightness: 0.26),
            accent: Color(hue: 0.10, saturation: 0.42, brightness: 0.74),
            highlight: Color(white: 0.42),
            ink: Color(white: 0.93),
            subtleInk: Color(white: 0.68)
        )
    ]

    static func palette(for index: Int) -> SleevePalette {
        let safeIndex = abs(index) % presets.count
        return presets[safeIndex]
    }
}

struct VinylSleeveArtwork: View {
    let title: String
    let artist: String
    let label: String
    let year: Int
    let style: SleeveArtworkStyle
    let paletteIndex: Int
    var cornerRadius: CGFloat = 10
    var showTypography: Bool = true

    init(
        record: VinylRecord,
        cornerRadius: CGFloat = 10,
        showTypography: Bool = true
    ) {
        self.title = record.title
        self.artist = record.artist
        self.label = record.label
        self.year = record.year
        self.style = record.artworkStyle
        self.paletteIndex = record.paletteIndex
        self.cornerRadius = cornerRadius
        self.showTypography = showTypography
    }

    init(
        title: String,
        artist: String,
        label: String,
        year: Int,
        style: SleeveArtworkStyle,
        paletteIndex: Int,
        cornerRadius: CGFloat = 10,
        showTypography: Bool = true
    ) {
        self.title = title
        self.artist = artist
        self.label = label
        self.year = year
        self.style = style
        self.paletteIndex = paletteIndex
        self.cornerRadius = cornerRadius
        self.showTypography = showTypography
    }

    private var palette: SleevePalette {
        SleevePalette.palette(for: paletteIndex)
    }

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            context.fill(Path(bounds), with: .color(palette.background))

            drawMotif(in: &context, size: size)
            drawSubtleSleeveSheen(in: &context, size: size)

            if showTypography && size.width >= 96 {
                drawSleeveTypography(in: &context, size: size)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(.rect(cornerRadius: cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius)
                .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
        }
        .accessibilityHidden(true)
    }

    private func drawMotif(in context: inout GraphicsContext, size: CGSize) {
        let w = size.width
        let h = size.height

        switch style {
        case .blueNoteBlocks:
            // Asymmetric modernist jazz sleeve blocks + brass horn arc
            let leftBlock = CGRect(x: 0, y: h * 0.36, width: w * 0.56, height: h * 0.64)
            context.fill(Path(leftBlock), with: .color(palette.secondary))

            let accentBar = CGRect(x: w * 0.56, y: h * 0.36, width: w * 0.08, height: h * 0.64)
            context.fill(Path(accentBar), with: .color(palette.accent))

            var arc = Path()
            arc.addArc(
                center: CGPoint(x: w * 0.74, y: h * 0.60),
                radius: w * 0.20,
                startAngle: .degrees(0),
                endAngle: .degrees(360),
                clockwise: false
            )
            context.stroke(arc, with: .color(palette.highlight.opacity(0.85)), lineWidth: max(2, w * 0.03))

            var innerDot = Path()
            innerDot.addEllipse(in: CGRect(x: w * 0.695, y: h * 0.555, width: w * 0.09, height: w * 0.09))
            context.fill(innerDot, with: .color(palette.highlight))

        case .ambientHorizon:
            // Minimalist architectural strata & airport coordinate grid
            let band1 = CGRect(x: 0, y: h * 0.50, width: w, height: h * 0.14)
            let band2 = CGRect(x: 0, y: h * 0.64, width: w, height: h * 0.18)
            context.fill(Path(band1), with: .color(palette.secondary))
            context.fill(Path(band2), with: .color(palette.accent.opacity(0.32)))

            var grid = Path()
            for step in 1...5 {
                let x = w * CGFloat(step) / 6.0
                grid.move(to: CGPoint(x: x, y: h * 0.38))
                grid.addLine(to: CGPoint(x: x, y: h * 0.90))
            }
            for step in 0...3 {
                let y = h * (0.44 + CGFloat(step) * 0.13)
                grid.move(to: CGPoint(x: w * 0.08, y: y))
                grid.addLine(to: CGPoint(x: w * 0.92, y: y))
            }
            context.stroke(grid, with: .color(palette.accent.opacity(0.45)), lineWidth: max(0.8, w * 0.006))

            let marker = CGRect(x: w * 0.66, y: h * 0.56, width: w * 0.16, height: h * 0.16)
            context.fill(Path(marker), with: .color(palette.accent))

        case .rainbowSpectrum:
            // Stacked warm polychromatic horizon bands
            let stripeColors = [
                palette.secondary,
                palette.accent,
                palette.highlight,
                palette.secondary.opacity(0.72),
                palette.accent.opacity(0.65)
            ]
            for idx in 0..<stripeColors.count {
                let y = h * (0.42 + CGFloat(idx) * 0.095)
                let rect = CGRect(x: w * 0.08, y: y, width: w * 0.84, height: h * 0.052)
                context.fill(Path(rect), with: .color(stripeColors[idx]))
            }

            var slash = Path()
            slash.move(to: CGPoint(x: w * 0.62, y: h * 0.38))
            slash.addLine(to: CGPoint(x: w * 0.90, y: h * 0.90))
            slash.addLine(to: CGPoint(x: w * 0.78, y: h * 0.90))
            slash.addLine(to: CGPoint(x: w * 0.50, y: h * 0.38))
            slash.closeSubpath()
            context.fill(slash, with: .color(palette.background.opacity(0.75)))

        case .impulseStripes:
            // Bold vertical Impulse! monolith bars + vinyl disc silhouette
            let leftCol = CGRect(x: w * 0.08, y: h * 0.38, width: w * 0.16, height: h * 0.54)
            let midCol = CGRect(x: w * 0.28, y: h * 0.46, width: w * 0.10, height: h * 0.46)
            context.fill(Path(leftCol), with: .color(palette.secondary))
            context.fill(Path(midCol), with: .color(palette.accent))

            let discRect = CGRect(x: w * 0.44, y: h * 0.44, width: w * 0.48, height: w * 0.48)
            context.fill(Path(ellipseIn: discRect), with: .color(palette.highlight))

            let centerLabel = CGRect(x: w * 0.60, y: h * 0.60, width: w * 0.16, height: w * 0.16)
            context.fill(Path(ellipseIn: centerLabel), with: .color(palette.secondary))

            let spindle = CGRect(x: w * 0.665, y: h * 0.665, width: w * 0.03, height: w * 0.03)
            context.fill(Path(ellipseIn: spindle), with: .color(palette.background))

        case .acidGrid:
            // Minimal Bauhaus concentric circle + geometric chevron emblem
            let outer = CGRect(x: w * 0.22, y: h * 0.38, width: w * 0.56, height: w * 0.56)
            context.fill(Path(ellipseIn: outer), with: .color(palette.secondary))

            let inner = CGRect(x: w * 0.32, y: h * 0.48, width: w * 0.36, height: w * 0.36)
            context.fill(Path(ellipseIn: inner), with: .color(palette.background))

            var glyph = Path()
            glyph.move(to: CGPoint(x: w * 0.36, y: h * 0.78))
            glyph.addLine(to: CGPoint(x: w * 0.50, y: h * 0.51))
            glyph.addLine(to: CGPoint(x: w * 0.64, y: h * 0.78))
            context.stroke(glyph, with: .color(palette.secondary), lineWidth: max(2.5, w * 0.055))

            var crossBar = Path()
            crossBar.move(to: CGPoint(x: w * 0.42, y: h * 0.69))
            crossBar.addLine(to: CGPoint(x: w * 0.66, y: h * 0.69))
            context.stroke(crossBar, with: .color(palette.accent), lineWidth: max(2, w * 0.038))

        case .classicCrest:
            // Warm linen frame with twin sculptural arcs
            let frameRect = CGRect(x: w * 0.08, y: h * 0.38, width: w * 0.84, height: h * 0.54)
            context.fill(Path(frameRect), with: .color(palette.highlight))

            var leftArc = Path()
            leftArc.addArc(
                center: CGPoint(x: w * 0.38, y: h * 0.65),
                radius: w * 0.20,
                startAngle: .degrees(30),
                endAngle: .degrees(330),
                clockwise: false
            )
            context.stroke(leftArc, with: .color(palette.secondary), lineWidth: max(2, w * 0.035))

            var rightArc = Path()
            rightArc.addArc(
                center: CGPoint(x: w * 0.62, y: h * 0.65),
                radius: w * 0.20,
                startAngle: .degrees(210),
                endAngle: .degrees(150),
                clockwise: false
            )
            context.stroke(rightArc, with: .color(palette.accent), lineWidth: max(2, w * 0.035))

        case .pacificPortrait:
            // Sun-bleached split-panel cool jazz frame
            let upperRight = CGRect(x: w * 0.48, y: 0, width: w * 0.52, height: h * 0.54)
            context.fill(Path(upperRight), with: .color(palette.highlight.opacity(0.45)))

            let lowerWarm = CGRect(x: 0, y: h * 0.54, width: w * 0.62, height: h * 0.46)
            context.fill(Path(lowerWarm), with: .color(palette.secondary))

            let sun = CGRect(x: w * 0.54, y: h * 0.42, width: w * 0.34, height: w * 0.34)
            context.fill(Path(ellipseIn: sun), with: .color(palette.accent))

        case .nocturneLines:
            // Rain-streaked halftone vertical bars on midnight ground
            for idx in 0..<11 {
                let x = w * (0.08 + CGFloat(idx) * 0.078)
                let heightRatio: CGFloat = idx.isMultiple(of: 2) ? 0.46 : 0.32
                let bar = CGRect(x: x, y: h * 0.42, width: w * 0.032, height: h * heightRatio)
                let fillColor = idx == 7 ? palette.accent : palette.secondary
                context.fill(Path(bar), with: .color(fillColor))
            }

            let horizon = CGRect(x: w * 0.08, y: h * 0.86, width: w * 0.84, height: max(1.5, h * 0.015))
            context.fill(Path(horizon), with: .color(palette.highlight))
        }
    }

    private func drawSubtleSleeveSheen(in context: inout GraphicsContext, size: CGSize) {
        // Subtle vinyl ring impression evoking a physical 12" LP jacket
        let inset = size.width * 0.04
        let ringRect = CGRect(
            x: inset,
            y: inset,
            width: size.width - inset * 2,
            height: size.height - inset * 2
        )
        context.stroke(
            Path(ellipseIn: ringRect),
            with: .color(palette.ink.opacity(0.06)),
            lineWidth: max(0.75, size.width * 0.012)
        )
    }

    private func drawSleeveTypography(in context: inout GraphicsContext, size: CGSize) {
        let padding = size.width * 0.085
        let maxTextWidth = size.width - padding * 2

        let artistText = Text(artist)
            .font(.caption.weight(.semibold))
            .foregroundStyle(palette.subtleInk)
        let resolvedArtist = context.resolve(artistText)
        let artistScale = min(1.0, maxTextWidth / max(1, resolvedArtist.measure(in: size).width))

        context.drawLayer { layer in
            layer.translateBy(x: padding, y: padding)
            layer.scaleBy(x: artistScale, y: artistScale)
            layer.draw(resolvedArtist, at: .zero, anchor: .topLeading)
        }

        let titleFont: Font = size.width > 180
            ? .title3.weight(.bold).leading(.tight)
            : .subheadline.weight(.bold).leading(.tight)

        let titleText = Text(title)
            .font(titleFont)
            .fontDesign(.serif)
            .foregroundStyle(palette.ink)
        let resolvedTitle = context.resolve(titleText)
        let titleRect = CGRect(
            x: padding,
            y: padding + size.height * 0.11,
            width: maxTextWidth,
            height: size.height * 0.24
        )
        context.draw(resolvedTitle, in: titleRect)

        if size.width >= 150 {
            let catalogLine = "\(label) · \(year)"
            let labelText = Text(catalogLine)
                .font(.caption.monospacedDigit())
                .foregroundStyle(palette.subtleInk)
            let resolvedLabel = context.resolve(labelText)
            context.draw(
                resolvedLabel,
                at: CGPoint(x: size.width - padding, y: size.height - padding * 0.8),
                anchor: .bottomTrailing
            )
        }
    }
}
