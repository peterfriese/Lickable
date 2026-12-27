import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

public struct ComparisonPair: Sendable, Equatable, Codable {
    public let stateName: String
    public let pathA: String
    public let pathB: String

    public init(stateName: String, pathA: String, pathB: String) {
        self.stateName = stateName
        self.pathA = pathA
        self.pathB = pathB
    }
}

public struct ContactSheetResult: Sendable, Equatable, Codable {
    public let stateName: String
    public let outputPNGPath: String
    public let width: Int
    public let height: Int
    public let pathA: String
    public let pathB: String

    public init(
        stateName: String,
        outputPNGPath: String,
        width: Int,
        height: Int,
        pathA: String,
        pathB: String
    ) {
        self.stateName = stateName
        self.outputPNGPath = outputPNGPath
        self.width = width
        self.height = height
        self.pathA = pathA
        self.pathB = pathB
    }
}

public enum MediaError: Error, LocalizedError {
    case unreadableImage(String)
    case contextCreationFailed
    case writeFailed(String)
    case noPairsFound(String, String)

    public var errorDescription: String? {
        switch self {
        case .unreadableImage(let path): return "Unable to decode PNG/image at '\(path)'."
        case .contextCreationFailed: return "Failed to create CoreGraphics bitmap context."
        case .writeFailed(let path): return "Failed to write output PNG at '\(path)'."
        case .noPairsFound(let a, let b): return "No matching image pairs found between '\(a)' and '\(b)'."
        }
    }
}

public enum ContactSheetCompositor {
    public static func discoverPairs(pathA: String, pathB: String) throws -> [ComparisonPair] {
        let fm = FileManager.default
        var isDirA: ObjCBool = false
        var isDirB: ObjCBool = false
        let existsA = fm.fileExists(atPath: pathA, isDirectory: &isDirA)
        let existsB = fm.fileExists(atPath: pathB, isDirectory: &isDirB)
        guard existsA && existsB else {
            throw MediaError.noPairsFound(pathA, pathB)
        }

        if !isDirA.boolValue && !isDirB.boolValue {
            let name = URL(fileURLWithPath: pathA).deletingPathExtension().lastPathComponent
            return [ComparisonPair(stateName: formatStateLabel(name), pathA: pathA, pathB: pathB)]
        }

        guard isDirA.boolValue && isDirB.boolValue else {
            throw MediaError.noPairsFound(pathA, pathB)
        }

        let exts: Set<String> = ["png", "jpg", "jpeg", "webp"]
        let filesA = (try? fm.contentsOfDirectory(atPath: pathA)) ?? []
        let filesB = Set((try? fm.contentsOfDirectory(atPath: pathB)) ?? [])

        var pairs: [ComparisonPair] = []
        for file in filesA.sorted() {
            let ext = URL(fileURLWithPath: file).pathExtension.lowercased()
            guard exts.contains(ext), filesB.contains(file) else { continue }
            let stem = URL(fileURLWithPath: file).deletingPathExtension().lastPathComponent
            pairs.append(ComparisonPair(
                stateName: formatStateLabel(stem),
                pathA: URL(fileURLWithPath: pathA).appendingPathComponent(file).path,
                pathB: URL(fileURLWithPath: pathB).appendingPathComponent(file).path
            ))
        }

        guard !pairs.isEmpty else {
            throw MediaError.noPairsFound(pathA, pathB)
        }
        return pairs
    }

    public static func renderPair(
        _ pair: ComparisonPair,
        labelA: String,
        labelB: String,
        outputPath: String,
        maxPanelHeight: Int = 1400
    ) throws -> ContactSheetResult {
        guard let imageA = loadCGImage(at: pair.pathA) else {
            throw MediaError.unreadableImage(pair.pathA)
        }
        guard let imageB = loadCGImage(at: pair.pathB) else {
            throw MediaError.unreadableImage(pair.pathB)
        }

        let targetHeight = min(max(imageA.height, imageB.height), maxPanelHeight)
        let scaleA = CGFloat(targetHeight) / CGFloat(max(imageA.height, 1))
        let scaleB = CGFloat(targetHeight) / CGFloat(max(imageB.height, 1))
        let drawWidthA = Int((CGFloat(imageA.width) * scaleA).rounded())
        let drawWidthB = Int((CGFloat(imageB.width) * scaleB).rounded())

        let outerMargin = 48
        let gap = 40
        let headerHeight = 96
        let badgeBarHeight = 48
        let footerHeight = 40

        let canvasWidth = outerMargin * 2 + drawWidthA + gap + drawWidthB
        let canvasHeight = headerHeight + badgeBarHeight + targetHeight + footerHeight

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: canvasWidth,
            height: canvasHeight,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw MediaError.contextCreationFailed
        }

        ctx.interpolationQuality = .high
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)

        // Dark Titanium backdrop (#0D0F14)
        ctx.setFillColor(CGColor(red: 0.051, green: 0.059, blue: 0.078, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: canvasWidth, height: canvasHeight))

        // Top Title Header (note CoreGraphics origin is bottom-left)
        let titleY = CGFloat(canvasHeight - 54)
        drawText(
            "Lickable A/B Comparison · \(pair.stateName)",
            at: CGPoint(x: CGFloat(outerMargin), y: titleY),
            fontSize: 28,
            bold: true,
            color: CGColor(red: 0.96, green: 0.97, blue: 0.99, alpha: 1.0),
            in: ctx
        )

        // Subtle divider below header
        ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.12))
        ctx.setLineWidth(1.5)
        let dividerY = CGFloat(canvasHeight - headerHeight + 10)
        ctx.move(to: CGPoint(x: CGFloat(outerMargin), y: dividerY))
        ctx.addLine(to: CGPoint(x: CGFloat(canvasWidth - outerMargin), y: dividerY))
        ctx.strokePath()

        let panelY = CGFloat(footerHeight)
        let rectA = CGRect(x: CGFloat(outerMargin), y: panelY, width: CGFloat(drawWidthA), height: CGFloat(targetHeight))
        let rectB = CGRect(x: CGFloat(outerMargin + drawWidthA + gap), y: panelY, width: CGFloat(drawWidthB), height: CGFloat(targetHeight))

        // Variant A Badge + Frame
        drawVariantBadge(
            text: "A — \(labelA)",
            x: rectA.minX,
            y: rectA.maxY + 14,
            pillColor: CGColor(red: 0.12, green: 0.42, blue: 0.88, alpha: 0.95),
            in: ctx
        )
        drawFramedImage(imageA, in: rectA, ctx: ctx)

        // Variant B Badge + Frame
        drawVariantBadge(
            text: "B — \(labelB)",
            x: rectB.minX,
            y: rectB.maxY + 14,
            pillColor: CGColor(red: 0.92, green: 0.34, blue: 0.36, alpha: 0.95),
            in: ctx
        )
        drawFramedImage(imageB, in: rectB, ctx: ctx)

        // Footer watermark
        drawText(
            "Rendered natively by Lickable CoreGraphics Compositor",
            at: CGPoint(x: CGFloat(outerMargin), y: 14),
            fontSize: 13,
            bold: false,
            color: CGColor(red: 0.56, green: 0.60, blue: 0.68, alpha: 1.0),
            in: ctx
        )

        guard let outputImage = ctx.makeImage() else {
            throw MediaError.contextCreationFailed
        }

        let outURL = URL(fileURLWithPath: outputPath)
        try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try writePNG(outputImage, to: outURL)

        return ContactSheetResult(
            stateName: pair.stateName,
            outputPNGPath: outURL.path,
            width: canvasWidth,
            height: canvasHeight,
            pathA: pair.pathA,
            pathB: pair.pathB
        )
    }

    public static func loadCGImage(at path: String) -> CGImage? {
        let url = URL(fileURLWithPath: path)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    public static func writePNG(_ image: CGImage, to url: URL) throws {
        guard let dest = CGImageDestinationCreateWithURL(
            url as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw MediaError.writeFailed(url.path)
        }
        CGImageDestinationAddImage(dest, image, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw MediaError.writeFailed(url.path)
        }
    }

    private static func drawFramedImage(_ image: CGImage, in rect: CGRect, ctx: CGContext) {
        ctx.saveGState()
        let cornerRadius: CGFloat = 18
        let path = CGPath(roundedRect: rect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
        ctx.addPath(path)
        ctx.clip()
        ctx.draw(image, in: rect)
        ctx.restoreGState()

        ctx.saveGState()
        ctx.setStrokeColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.18))
        ctx.setLineWidth(2.0)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawVariantBadge(text: String, x: CGFloat, y: CGFloat, pillColor: CGColor, in ctx: CGContext) {
        let font = CTFontCreateWithName("HelveticaNeue-Bold" as CFString, 17, nil)
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(red: 1, green: 1, blue: 1, alpha: 1),
        ]
        let attrStr = NSAttributedString(string: text, attributes: attrs)
        let line = CTLineCreateWithAttributedString(attrStr)
        let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)

        let padH: CGFloat = 14
        let pillHeight: CGFloat = 32
        let pillRect = CGRect(x: x, y: y - 7, width: bounds.width + padH * 2, height: pillHeight)
        let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillHeight / 2, cornerHeight: pillHeight / 2, transform: nil)

        ctx.saveGState()
        ctx.setFillColor(pillColor)
        ctx.addPath(pillPath)
        ctx.fillPath()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: x + padH, y: y + 2)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func drawText(
        _ text: String,
        at point: CGPoint,
        fontSize: CGFloat,
        bold: Bool,
        color: CGColor,
        in ctx: CGContext
    ) {
        let fontName = (bold ? "HelveticaNeue-Bold" : "HelveticaNeue") as CFString
        let font = CTFontCreateWithName(fontName, fontSize, nil)
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): color,
        ]
        let attrStr = NSAttributedString(string: text, attributes: attrs)
        let line = CTLineCreateWithAttributedString(attrStr)

        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = point
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func formatStateLabel(_ stem: String) -> String {
        stem
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .map { part in
                let lower = part.lowercased()
                if lower == "ax" || lower == "ax2" || lower == "ax3" || lower == "ios" {
                    return lower.uppercased()
                }
                if lower == "ipad" { return "iPad" }
                if lower == "iphone" { return "iPhone" }
                return part.prefix(1).uppercased() + part.dropFirst().lowercased()
            }
            .joined(separator: " ")
    }
}
