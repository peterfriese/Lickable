import ArgumentParser
import Foundation
import LickableRules

struct ContrastCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "contrast",
        abstract: "Audit Assets.xcassets color sets for WCAG 2.1 AA/AAA contrast across Light, Dark, Elevated Dark, and High Contrast."
    )

    @Argument(help: "Path to project directory or .xcassets bundle (defaults to current directory).")
    var path: String = "."

    @Option(name: .long, help: "Output format: markdown or json.")
    var format: String = "markdown"

    @Option(name: .long, help: "Minimum WCAG contrast ratio threshold (default: 4.5 for AA normal text; use 3.0 for large/UI).")
    var minRatio: Double = 4.5

    @Flag(name: .long, help: "Exit with code 1 if any color set fails contrast or lacks a Dark appearance variant.")
    var strict: Bool = false

    func run() async throws {
        guard format == "markdown" || format == "json" else {
            throw ValidationError("--format must be 'markdown' or 'json'.")
        }
        let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
        guard FileManager.default.fileExists(atPath: resolvedPath) else {
            throw ValidationError("Target path '\(path)' does not exist.")
        }

        let report = AssetContrastEngine.audit(targetPath: resolvedPath, minRatio: minRatio)

        if format == "json" {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(report)
            if let str = String(data: data, encoding: .utf8) {
                print(str)
            }
        } else {
            print(renderMarkdown(report))
        }

        if strict && (report.failingChecks > 0 || report.missingDarkVariants > 0) {
            throw ExitCode(1)
        }
    }

    private func renderMarkdown(_ report: ContrastReport) -> String {
        var lines: [String] = []
        lines.append("# Lickable Asset Catalog WCAG Contrast Audit")
        lines.append("")
        lines.append("- **Target:** `\(report.target)`")
        lines.append("- **Threshold:** `\(String(format: "%.1f", report.minRatio)):1`")
        lines.append("- **Color Sets Scanned:** \(report.colorSetsScanned)")
        lines.append("- **Checks:** \(report.totalChecks) total (`\(report.passingChecks)` pass, `\(report.failingChecks)` fail) · Missing Dark variants: `\(report.missingDarkVariants)`")
        lines.append("")

        if report.colorSets.isEmpty {
            lines.append("No `*.colorset/Contents.json` color sets found under target path.")
            return lines.joined(separator: "\n")
        }

        for set in report.colorSets {
            let darkBadge = set.hasDarkVariant ? "Dark ✓" : "Dark ✗"
            let hcBadge = set.hasHighContrastVariant ? " · High Contrast ✓" : ""
            lines.append("## `\(set.name)` (\(darkBadge)\(hcBadge))")
            lines.append("_`\(set.relativePath)`_")
            lines.append("")
            lines.append("| Appearance | Color | Surface Ground | Ratio | Grade | Status |")
            lines.append("| :--- | :--- | :--- | :---: | :---: | :---: |")
            for c in set.checks {
                let status = c.passesThreshold ? "PASS" : "**FAIL**"
                lines.append("| \(c.appearance) | `\(c.foregroundHex)` | `\(c.backgroundName)` (`\(c.backgroundHex)`) | \(String(format: "%.2f", c.ratio)):1 | \(c.grade.rawValue) | \(status) |")
            }
            lines.append("")
        }

        return lines.joined(separator: "\n")
    }
}
