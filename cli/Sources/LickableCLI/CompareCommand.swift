import ArgumentParser
import Foundation
import LickableMedia

struct CompareCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "compare",
        abstract: "Composite paired Variant A / Variant B Simulator PNGs into labeled CoreGraphics contact sheets + an interactive HTML review gallery."
    )

    @Option(name: .long, help: "Path to Variant A PNG file or directory of PNGs.")
    var a: String

    @Option(name: .long, help: "Path to Variant B PNG file or directory of PNGs.")
    var b: String

    @Option(name: .long, help: "Display label for Variant A.")
    var labelA: String = "Current"

    @Option(name: .long, help: "Display label for Variant B.")
    var labelB: String = "Proposed"

    @Option(name: .long, help: "Comparison title.")
    var title: String = "Lickable A/B Visual Review"

    @Option(name: .long, help: "Output directory for contact sheet PNGs, HTML gallery, and Markdown summary.")
    var output: String = ".lickable/compare"

    @Flag(name: .long, inversion: .prefixedNo, help: "Embed PNGs as base64 in the single-file HTML gallery (default: true).")
    var embedImages: Bool = true

    @Flag(name: .long, help: "Generate an anonymized Blind Pepsi-Challenge gallery (Candidate X vs. Candidate Y) with per-screen voting and reveal.")
    var blind: Bool = false

    @Option(name: .long, help: "Optional deterministic integer seed for blind position randomization.")
    var seed: Int? = nil

    @Flag(name: .long, help: "Emit JSON summary output.")
    var json: Bool = false

    func run() async throws {
        let pairs = try ContactSheetCompositor.discoverPairs(pathA: a, pathB: b)
        let bundle = try ReviewGalleryGenerator.generateBundle(
            pairs: pairs,
            title: title,
            labelA: labelA,
            labelB: labelB,
            outputDirectory: output,
            embedImages: embedImages,
            blind: blind,
            blindSeed: seed
        )

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(bundle)
            if let str = String(data: data, encoding: .utf8) {
                print(str)
            }
            return
        }

        print("# Lickable Visual Comparison Generated")
        print("")
        print("- **Title:** \(bundle.title)")
        if bundle.blindMode {
            print("- **Mode:** Blind Pepsi Challenge (`Candidate X` vs. `Candidate Y`; randomized per screen)")
            if let keyPath = bundle.blindAnswerKeyPath {
                print("- **Answer Key:** `\(keyPath)`")
            }
        } else {
            print("- **Variants:** A (`\(bundle.labelA)`) vs. B (`\(bundle.labelB)`)")
        }
        print("- **Contact Sheets:** \(bundle.sheets.count)")
        for sheet in bundle.sheets {
            print("  - \(sheet.stateName): `\(sheet.outputPNGPath)` (\(sheet.width)×\(sheet.height))")
        }
        print("- **Interactive HTML Gallery:** `\(bundle.htmlGalleryPath)`")
        print("- **Markdown Summary:** `\(bundle.markdownSummaryPath)`")
    }
}
