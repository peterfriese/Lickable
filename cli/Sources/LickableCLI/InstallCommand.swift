import ArgumentParser
import Foundation
import LickableCore

struct InstallCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "install",
        abstract: "Detect installed coding agent harnesses (Antigravity, Claude Code, Cursor, Codex, OpenCode) and install Lickable."
    )

    @Option(name: .long, help: "Target harnesses: 'detected', 'all', or comma-separated (antigravity,claude,cursor,codex,opencode).")
    var harness: String = "detected"

    @Option(name: .long, help: "Path to the Lickable repository checkout (auto-detected by default).")
    var source: String?

    @Option(name: .long, help: "Install mode: symlink or copy (default: symlink).")
    var mode: String = "symlink"

    @Flag(name: .long, help: "Preview planned installation actions without modifying the filesystem.")
    var dryRun: Bool = false

    @Flag(name: .long, help: "Emit JSON output.")
    var json: Bool = false

    func run() async throws {
        try InstallSupport.execute(
            verb: "Install",
            harnessArg: harness,
            sourceArg: source,
            modeArg: mode,
            dryRun: dryRun,
            json: json
        )
    }
}

struct UpdateCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "update",
        abstract: "Sync or refresh Lickable skills, rules, and plugin links across detected coding agent harnesses."
    )

    @Option(name: .long, help: "Target harnesses: 'detected', 'all', or comma-separated (antigravity,claude,cursor,codex,opencode).")
    var harness: String = "detected"

    @Option(name: .long, help: "Path to the Lickable repository checkout (auto-detected by default).")
    var source: String?

    @Option(name: .long, help: "Install mode: symlink or copy (default: symlink).")
    var mode: String = "symlink"

    @Flag(name: .long, help: "Preview planned update actions without modifying the filesystem.")
    var dryRun: Bool = false

    @Flag(name: .long, help: "Emit JSON output.")
    var json: Bool = false

    func run() async throws {
        try InstallSupport.execute(
            verb: "Update",
            harnessArg: harness,
            sourceArg: source,
            modeArg: mode,
            dryRun: dryRun,
            json: json
        )
    }
}

enum InstallSupport {
    static func execute(
        verb: String,
        harnessArg: String,
        sourceArg: String?,
        modeArg: String,
        dryRun: Bool,
        json: Bool
    ) throws {
        guard let installMode = InstallMode(rawValue: modeArg.lowercased()) else {
            throw ValidationError("--mode must be 'symlink' or 'copy'.")
        }
        guard let sourceRoot = HarnessInstaller.resolveSourceRoot(explicit: sourceArg) else {
            throw ValidationError("Could not locate Lickable repository root (pass --source /path/to/Lickable).")
        }

        let targets: [AgentHarness]
        let lower = harnessArg.lowercased()
        if lower == "all" {
            targets = AgentHarness.allCases
        } else if lower == "detected" {
            let detected = HarnessInstaller.detectHarnesses()
            targets = detected.isEmpty ? [.antigravity, .codex] : detected
        } else {
            let parts = lower.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            var parsed: [AgentHarness] = []
            for p in parts {
                guard let h = AgentHarness(rawValue: p) else {
                    throw ValidationError("Unknown harness '\(p)'. Valid options: antigravity, claude, cursor, codex, opencode.")
                }
                parsed.append(h)
            }
            targets = parsed
        }

        let report = try HarnessInstaller.install(
            sourceRoot: sourceRoot,
            harnesses: targets,
            mode: installMode,
            dryRun: dryRun
        )

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(report)
            if let str = String(data: data, encoding: .utf8) { print(str) }
            return
        }

        print("# Lickable \(verb)\(dryRun ? " (Dry Run)" : "")")
        print("")
        print("- **Source:** `\(report.sourceRoot)`")
        print("- **Mode:** `\(report.mode.rawValue)`")
        print("")
        for action in report.actions {
            let badge = action.detected ? "detected" : "explicit"
            print("- **\(action.harness.displayName)** (`\(action.harness.rawValue)` · \(badge)) — **\(action.status)**")
            for p in action.installedPaths {
                print("  - `\(p)`")
            }
        }
    }
}
