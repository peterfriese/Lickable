import ArgumentParser
import Foundation
import LickableCore
import LickableRules

struct IgnoresCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "ignores",
        abstract: "Manage structured rule suppressions in .lickable/ignores.json.",
        subcommands: [
            ListIgnores.self,
            AddIgnore.self,
            VerifyIgnores.self,
            PruneIgnores.self,
        ],
        defaultSubcommand: ListIgnores.self
    )

    struct ListIgnores: AsyncParsableCommand {
        static let configuration = CommandConfiguration(commandName: "list", abstract: "List all entries in .lickable/ignores.json.")

        @Argument(help: "Project root path.")
        var path: String = "."

        @Flag(name: .long, help: "Emit JSON output.")
        var json: Bool = false

        func run() async throws {
            let root = URL(fileURLWithPath: path).standardizedFileURL.path
            let file = IgnoreStore.load(from: root)

            if json {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let data = try encoder.encode(file)
                if let str = String(data: data, encoding: .utf8) { print(str) }
                return
            }

            if file.ignores.isEmpty {
                print("No ignore entries in `.lickable/ignores.json`.")
                return
            }

            print("# Lickable Ignores (\(file.ignores.count))")
            print("")
            for (idx, entry) in file.ignores.enumerated() {
                let loc = entry.line.map { "\(entry.file):\($0)" } ?? entry.file
                let moment = entry.signatureMoment.map { " [Signature Moment: `\($0)`]" } ?? ""
                print("\(idx + 1). `\(entry.rule)` at `\(loc)`\(moment) — \(entry.reason)")
            }
        }
    }

    struct AddIgnore: AsyncParsableCommand {
        static let configuration = CommandConfiguration(commandName: "add", abstract: "Add a structured ignore entry with rationale.")

        @Option(name: .long, help: "Rule ID to ignore (e.g., LK-S01 or *).")
        var rule: String

        @Option(name: .long, help: "Relative path to the Swift file.")
        var file: String

        @Option(name: .long, help: "Optional specific 1-based line number.")
        var line: Int?

        @Option(name: .long, help: "Required rationale explaining why this exception is intentional.")
        var reason: String

        @Option(name: .long, help: "Optional BRAND.md signature moment ID.")
        var signatureMoment: String?

        @Argument(help: "Project root path.")
        var path: String = "."

        func run() async throws {
            let trimmedReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedReason.isEmpty else {
                throw ValidationError("--reason must not be empty.")
            }
            let root = URL(fileURLWithPath: path).standardizedFileURL.path
            var ignoreFile = IgnoreStore.load(from: root)
            let entry = IgnoreEntry(
                rule: rule.uppercased(),
                file: file,
                line: line,
                reason: trimmedReason,
                signatureMoment: signatureMoment
            )
            ignoreFile.ignores.append(entry)
            try IgnoreStore.save(ignoreFile, to: root)
            print("Added ignore for `\(entry.rule)` at `\(entry.file)\(entry.line.map { ":\($0)" } ?? "")` to `.lickable/ignores.json`.")
        }
    }

    struct VerifyIgnores: AsyncParsableCommand {
        static let configuration = CommandConfiguration(commandName: "verify", abstract: "Report stale ignores that no longer match any finding.")

        @Argument(help: "Project root path.")
        var path: String = "."

        func run() async throws {
            let root = URL(fileURLWithPath: path).standardizedFileURL.path
            let project = ProjectInspector.inspect(path: root)
            if project.ignores.ignores.isEmpty {
                print("No ignores to verify.")
                return
            }

            let engine = RuleEngine()
            let report = await engine.scan(
                targetPath: root,
                project: project,
                options: ScanOptions(minSeverity: .info, applyIgnores: true)
            )

            let matched = Set(report.matchedIgnoreIndices)
            var stale: [(Int, IgnoreEntry)] = []
            for (idx, entry) in project.ignores.ignores.enumerated() where !matched.contains(idx) {
                stale.append((idx, entry))
            }

            if stale.isEmpty {
                print("All \(project.ignores.ignores.count) ignore entries are active and valid.")
                return
            }

            print("Found \(stale.count) stale ignore(s):")
            for (_, entry) in stale {
                let loc = entry.line.map { "\(entry.file):\($0)" } ?? entry.file
                print("- `\(entry.rule)` at `\(loc)` — \(entry.reason)")
            }
            throw ExitCode(1)
        }
    }

    struct PruneIgnores: AsyncParsableCommand {
        static let configuration = CommandConfiguration(commandName: "prune", abstract: "Remove stale ignores from .lickable/ignores.json.")

        @Argument(help: "Project root path.")
        var path: String = "."

        func run() async throws {
            let root = URL(fileURLWithPath: path).standardizedFileURL.path
            let project = ProjectInspector.inspect(path: root)
            if project.ignores.ignores.isEmpty {
                print("No ignores to prune.")
                return
            }

            let engine = RuleEngine()
            let report = await engine.scan(
                targetPath: root,
                project: project,
                options: ScanOptions(minSeverity: .info, applyIgnores: true)
            )

            let matched = Set(report.matchedIgnoreIndices)
            let kept = project.ignores.ignores.enumerated()
                .filter { matched.contains($0.offset) }
                .map { $0.element }
            let removedCount = project.ignores.ignores.count - kept.count

            if removedCount == 0 {
                print("No stale ignores found; `.lickable/ignores.json` unchanged.")
                return
            }

            var updated = project.ignores
            updated.ignores = kept
            try IgnoreStore.save(updated, to: root)
            print("Pruned \(removedCount) stale ignore(s); \(kept.count) active ignore(s) remaining.")
        }
    }
}
