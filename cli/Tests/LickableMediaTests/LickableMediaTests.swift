import CoreGraphics
import Foundation
import Testing
@testable import LickableMedia

@Suite("LickableMedia Tests")
struct LickableMediaTests {
    private func createSolidPNG(at url: URL, width: Int, height: Int, r: CGFloat, g: CGFloat, b: CGFloat) throws {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw MediaError.contextCreationFailed
        }
        ctx.setFillColor(CGColor(red: r, green: g, blue: b, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        guard let img = ctx.makeImage() else {
            throw MediaError.contextCreationFailed
        }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try ContactSheetCompositor.writePNG(img, to: url)
    }

    @Test("ContactSheetCompositor & ReviewGalleryGenerator emit valid PNGs, HTML gallery, and Markdown summary")
    func compositeAndGenerateGallery() throws {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-media-\(UUID().uuidString)")
        let dirA = tmp.appendingPathComponent("variant-a")
        let dirB = tmp.appendingPathComponent("variant-b")
        let outDir = tmp.appendingPathComponent("output")
        defer { try? FileManager.default.removeItem(at: tmp) }

        try createSolidPNG(at: dirA.appendingPathComponent("compact-light.png"), width: 390, height: 844, r: 0.95, g: 0.95, b: 0.97)
        try createSolidPNG(at: dirB.appendingPathComponent("compact-light.png"), width: 390, height: 844, r: 0.98, g: 0.98, b: 1.0)
        try createSolidPNG(at: dirA.appendingPathComponent("compact-dark.png"), width: 390, height: 844, r: 0.08, g: 0.08, b: 0.10)
        try createSolidPNG(at: dirB.appendingPathComponent("compact-dark.png"), width: 390, height: 844, r: 0.12, g: 0.12, b: 0.16)

        let pairs = try ContactSheetCompositor.discoverPairs(pathA: dirA.path, pathB: dirB.path)
        #expect(pairs.count == 2)

        let bundle = try ReviewGalleryGenerator.generateBundle(
            pairs: pairs,
            title: "Inbox Row Polish",
            labelA: "Before",
            labelB: "After",
            outputDirectory: outDir.path,
            embedImages: true
        )

        #expect(bundle.sheets.count == 2)
        for sheet in bundle.sheets {
            let img = try #require(ContactSheetCompositor.loadCGImage(at: sheet.outputPNGPath))
            #expect(img.width == sheet.width)
            #expect(img.height == sheet.height)
            #expect(img.width > 390 * 2)
            #expect(img.height > 844)
        }

        let html = try String(contentsOfFile: bundle.htmlGalleryPath, encoding: .utf8)
        #expect(html.contains("Inbox Row Polish"))
        #expect(html.contains("data:image/png;base64,"))
        #expect(html.contains("Wipe Slider"))

        let md = try String(contentsOfFile: bundle.markdownSummaryPath, encoding: .utf8)
        #expect(md.contains("# Inbox Row Polish"))
        #expect(md.contains("compare-01-"))
    }
}
