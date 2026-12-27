import ArgumentParser
import Foundation
import LickableCore
import LickableRules

struct DetectCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "detect",
        abstract: "Run AST-backed SwiftUI canonical craft detection."
    )

    @Argument(help: "Path to a SwiftUI project directory or .swift file (defaults to current directory).")
    var path: String = "."

    @Option(name: .long, help: "Output format: markdown, json, or sarif.")
    var format: String = "markdown"

    @Option(name: .long, help: "Minimum severity to report: error, warn, or info.")
    var severity: String = "info"

    @Flag(name: .long, help: "Exit with code 1 if any error-level findings are detected.")
    var strict: Bool = false

    @Option(name: .long, help: "Override detected minimum iOS version (e.g., 18.0 or 26.0).")
    var iosVersion: String?

    @Option(name: .long, help: "Comma-separated list of Licks to run (e.g., core-ios,liquid-glass,accessibility).")
    var licks: String?

    @Flag(name: .long, help: "Include Tests/, UITests/, and *Tests.swift files.")
    var includeTests: Bool = false

    @Flag(name: .long, help: "Include #Preview and PreviewProvider blocks.")
    var includePreviews: Bool = false

    @Flag(name: .long, help: "Run built-in positive/negative AST self-test.")
    var selfTest: Bool = false

    func run() async throws {
        if selfTest {
            try runSelfTest()
            return
        }

        guard format == "markdown" || format == "json" || format == "sarif" else {
            throw ValidationError("--format must be 'markdown', 'json', or 'sarif'.")
        }
        guard let minSeverity = RuleSeverity(rawValue: severity.lowercased()) else {
            throw ValidationError("--severity must be 'error', 'warn', or 'info'.")
        }

        let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
        guard FileManager.default.fileExists(atPath: resolvedPath) else {
            throw ValidationError("Target path '\(path)' does not exist.")
        }

        var project = ProjectInspector.inspect(path: resolvedPath)
        if let iosVersion {
            guard let parsed = SemanticVersion(parsing: iosVersion) else {
                throw ValidationError("Invalid --ios-version '\(iosVersion)'.")
            }
            project = ProjectContext(
                rootPath: project.rootPath,
                appName: project.appName,
                minIOSVersion: parsed,
                detectedFromBuildFiles: project.detectedFromBuildFiles,
                targetsIPad: project.targetsIPad,
                targetsIPhoneDuo: project.targetsIPhoneDuo,
                offlinePosture: project.offlinePosture,
                platforms: project.platforms,
                productContract: project.productContract,
                brandContract: project.brandContract,
                hasLegacyDesignMD: project.hasLegacyDesignMD,
                config: project.config,
                ignores: project.ignores
            )
        }

        let overrideLicks: [String]? = licks.map {
            $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        }

        let engine = RuleEngine()
        let report = await engine.scan(
            targetPath: resolvedPath,
            project: project,
            options: ScanOptions(
                minSeverity: minSeverity,
                includeTests: includeTests,
                includePreviews: includePreviews,
                overrideLicks: overrideLicks,
                applyIgnores: true
            )
        )

        if format == "json" {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(report)
            if let str = String(data: data, encoding: .utf8) {
                print(str)
            }
        } else if format == "sarif" {
            print(try SARIFRenderer.render(report: report))
        } else {
            print(renderMarkdown(report))
        }

        if strict && report.errorCount > 0 {
            throw ExitCode(1)
        }
    }

    private func renderMarkdown(_ report: ScanReport) -> String {
        var lines: [String] = []
        lines.append("# Lickable SwiftUI AST Audit")
        lines.append("")
        lines.append("- **Target:** `\(report.target)`")
        lines.append("- **Min iOS:** `\(report.minIOSVersion)`")
        lines.append("- **Active Licks:** \(report.activeLicks.map { "`\($0)`" }.joined(separator: ", "))")
        lines.append("- **Files scanned:** \(report.filesScanned)")
        lines.append("- **Findings:** \(report.findings.count) total (`\(report.errorCount)` error, `\(report.warnCount)` warn, `\(report.infoCount)` info)\(report.suppressedCount > 0 ? " · `\(report.suppressedCount)` ignored" : "")")
        lines.append("")

        if report.findings.isEmpty {
            lines.append("No static anti-pattern findings detected. Proceed to live Simulator matrix verification.")
            return lines.joined(separator: "\n")
        }

        lines.append("| Rule | Severity | Location | Issue | Snippet |")
        lines.append("| :--- | :--- | :--- | :--- | :--- |")
        for f in report.findings {
            let escapedTitle = f.title.replacingOccurrences(of: "|", with: "\\|")
            let escapedSnippet = f.snippet
                .replacingOccurrences(of: "|", with: "\\|")
                .replacingOccurrences(of: "`", with: "'")
            lines.append("| `\(f.ruleID)` | **\(f.severity.rawValue.uppercased())** | `\(f.file):\(f.line)` | \(escapedTitle) | `\(escapedSnippet)` |")
        }

        lines.append("")
        lines.append("### Remediation Notes")
        lines.append("")
        var seen: Set<String> = []
        for f in report.findings where !seen.contains(f.ruleID) {
            seen.insert(f.ruleID)
            var note = "- **`\(f.ruleID)`** (\(f.title)): \(f.fix)"
            if let ref = f.appleDocRef {
                var refs: [String] = []
                if let doc = ref.xcodeDoc { refs.append("Xcode doc: `\(doc)`") }
                if let skill = ref.skill { refs.append("skill: `\(skill)`") }
                if let topic = ref.higTopic { refs.append("HIG: `\(topic)`") }
                if !refs.isEmpty {
                    note += " _(\(refs.joined(separator: " · ")))_"
                }
            }
            lines.append(note)
        }

        return lines.joined(separator: "\n")
    }

    private func runSelfTest() throws {
        let engine = RuleEngine()
        let project = ProjectContext(
            rootPath: "/tmp/SelfTest",
            appName: "SelfTest",
            minIOSVersion: SemanticVersion(major: 26, minor: 0),
            targetsIPad: true,
            targetsIPhoneDuo: true,
            offlinePosture: .offlineFirst
        )

        let violationsSource = """
        import SwiftUI

        struct BadEditorSheet: View {
            @State private var title = ""
            @Namespace private var ns
            let items = ["One", "Two"]

            var body: some View {
                List {
                    ForEach(Array(items.enumerated()), id: \\.offset) { _, item in
                        Button(item) {
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 13))
                        .glassEffect()
                    }
                    Divider()
                    Text("Tip: Swipe left to archive — Got it")
                        .font(.caption2)
                }
                .scrollContentBackground(.hidden)
                .background(Color(hex: "#F8F5F0"))
                .padding(.bottom, 34)
                .safeAreaInset(edge: .bottom) {
                    GeometryReader { geo in
                        Capsule()
                            .matchedGeometryEffect(id: "pill", in: ns)
                            .frame(width: min(geo.size.width, UIScreen.main.bounds.width))
                    }
                }
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Button("Done") {}
                    }
                    ToolbarItem {
                        Image(systemName: "plus.circle.fill")
                    }
                    ToolbarItem {
                        Text("Offline")
                    }
                }
                TextField("Title", text: $title)
            }
        }

        struct LegacyAnim: Animatable {
            var animatableData: AnimatablePair<CGFloat, CGFloat>
        }
        """

        let canonicalSource = """
        import SwiftUI

        struct NoteItem: Identifiable {
            let id: UUID
            let title: String
        }

        struct CanonicalView: View {
            let notes: [NoteItem]
            @State private var saveCount = 0

            var body: some View {
                List(notes) { note in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                        VStack(alignment: .leading, spacing: 4) {
                            Text(note.title)
                                .font(.headline)
                            Text("Tip: $5.00")
                                .font(.footnote)
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollDismissesKeyboard(.interactively)
                .sensoryFeedback(.success, trigger: saveCount)
                .background(Color(hex: "#111111")) // lickable:ignore LK-S12
                .safeAreaInset(edge: .bottom) {
                    Text("Mini Player")
                }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save", systemImage: "checkmark") {
                            saveCount += 1
                        }
                    }
                }
            }
        }

        #Preview {
            Text("Preview only")
                .font(.system(size: 10))
        }
        """

        let vReport = engine.scanSource(violationsSource, fileName: "ViolationsView.swift", project: project)
        let cReport = engine.scanSource(canonicalSource, fileName: "CanonicalView.swift", project: project)

        let expected: Set<String> = [
            "LK-S01", "LK-S02", "LK-S03", "LK-S04", "LK-S05", "LK-S06", "LK-S07",
            "LK-S08", "LK-S09", "LK-S10", "LK-S11", "LK-S12", "LK-S13", "LK-S14",
            "LK-S15", "LK-S18", "LK-K01", "LK-G01", "LK-R01", "LK-R02",
        ]
        let detected = Set(vReport.findings.map { $0.ruleID })
        let missing = expected.subtracting(detected).sorted()
        guard missing.isEmpty else {
            FileHandle.standardError.write(Data("SELF-TEST FAILED: Missing rules: \(missing.joined(separator: ", "))\n".utf8))
            throw ExitCode(1)
        }
        guard cReport.findings.isEmpty else {
            let unexpected = cReport.findings.map { "\($0.ruleID)@\($0.line)" }.joined(separator: ", ")
            FileHandle.standardError.write(Data("SELF-TEST FAILED: CanonicalView produced false positives: \(unexpected)\n".utf8))
            throw ExitCode(1)
        }

        print("SELF-TEST PASSED: Detected \(detected.count) AST rules on ViolationsView.swift; 0 false positives on CanonicalView.swift (including #Preview skipping, context-scoped LK-S07/LK-S08, dining Tip: $5.00, and inline suppression).")
    }
}
