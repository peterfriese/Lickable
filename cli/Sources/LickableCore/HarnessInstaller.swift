import Foundation

public enum AgentHarness: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
    case antigravity
    case claude
    case cursor
    case codex
    case opencode

    public var displayName: String {
        switch self {
        case .antigravity: return "Google Antigravity"
        case .claude: return "Claude Code"
        case .cursor: return "Cursor"
        case .codex: return "OpenAI Codex"
        case .opencode: return "OpenCode"
        }
    }
}

public enum InstallMode: String, Sendable, Equatable, Codable {
    case symlink
    case copy
}

public struct HarnessInstallAction: Sendable, Equatable, Codable {
    public let harness: AgentHarness
    public let detected: Bool
    public let status: String
    public let installedPaths: [String]
    public let notes: String?

    public init(
        harness: AgentHarness,
        detected: Bool,
        status: String,
        installedPaths: [String],
        notes: String? = nil
    ) {
        self.harness = harness
        self.detected = detected
        self.status = status
        self.installedPaths = installedPaths
        self.notes = notes
    }
}

public struct InstallReport: Sendable, Equatable, Codable {
    public let sourceRoot: String
    public let mode: InstallMode
    public let dryRun: Bool
    public let actions: [HarnessInstallAction]
}

public enum InstallerError: Error, LocalizedError {
    case invalidSourceRoot(String)

    public var errorDescription: String? {
        switch self {
        case .invalidSourceRoot(let path):
            return "Source path '\(path)' does not contain skills/lickable/SKILL.md."
        }
    }
}

public enum HarnessInstaller {
    public static func detectHarnesses(homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path) -> [AgentHarness] {
        let fm = FileManager.default
        var detected: [AgentHarness] = []

        if fm.fileExists(atPath: "\(homeDirectory)/.gemini") {
            detected.append(.antigravity)
        }
        if fm.fileExists(atPath: "\(homeDirectory)/.claude") {
            detected.append(.claude)
        }
        if fm.fileExists(atPath: "\(homeDirectory)/.cursor") {
            detected.append(.cursor)
        }
        if fm.fileExists(atPath: "\(homeDirectory)/.codex") || fm.fileExists(atPath: "\(homeDirectory)/.agents") {
            detected.append(.codex)
        }
        if fm.fileExists(atPath: "\(homeDirectory)/.config/opencode") {
            detected.append(.opencode)
        }
        return detected
    }

    public static func resolveSourceRoot(explicit: String?, currentDirectory: String = FileManager.default.currentDirectoryPath) -> String? {
        let fm = FileManager.default
        if let explicit {
            let std = URL(fileURLWithPath: explicit).standardizedFileURL.path
            if isValidSourceRoot(std, fm: fm) { return std }
            return nil
        }

        // Check current working directory and up to 3 parents (e.g., if run from cli/)
        var candidate = URL(fileURLWithPath: currentDirectory).standardizedFileURL
        for _ in 0..<4 {
            if isValidSourceRoot(candidate.path, fm: fm) {
                return candidate.path
            }
            candidate = candidate.deletingLastPathComponent()
        }

        // Check executable path ancestors (when invoked from cli/.build/release/lickable)
        if let execPath = CommandLine.arguments.first {
            var execCandidate = URL(fileURLWithPath: execPath).resolvingSymlinksInPath().deletingLastPathComponent()
            for _ in 0..<6 {
                if isValidSourceRoot(execCandidate.path, fm: fm) {
                    return execCandidate.path
                }
                execCandidate = execCandidate.deletingLastPathComponent()
            }
        }
        return nil
    }

    public static func install(
        sourceRoot: String,
        harnesses: [AgentHarness],
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path,
        mode: InstallMode = .symlink,
        dryRun: Bool = false
    ) throws -> InstallReport {
        let fm = FileManager.default
        let stdSource = URL(fileURLWithPath: sourceRoot).standardizedFileURL.path
        guard isValidSourceRoot(stdSource, fm: fm) else {
            throw InstallerError.invalidSourceRoot(stdSource)
        }

        let detectedSet = Set(detectHarnesses(homeDirectory: homeDirectory))
        let skillSource = "\(stdSource)/skills/lickable"
        let rulesSource = "\(stdSource)/rules/AGENTS.md"
        var actions: [HarnessInstallAction] = []

        for harness in harnesses {
            let isDetected = detectedSet.contains(harness)
            var paths: [String] = []

            switch harness {
            case .antigravity:
                // Full plugin symlink/copy to ~/.gemini/config/plugins/lickable
                let pluginDest = "\(homeDirectory)/.gemini/config/plugins/lickable"
                if !dryRun {
                    switch mode {
                    case .symlink:
                        try placeItem(from: stdSource, to: pluginDest, mode: .symlink, fm: fm)
                    case .copy:
                        try copyAntigravityPluginPayload(from: stdSource, to: pluginDest, fm: fm)
                    }
                }
                paths.append(pluginDest)

            case .claude:
                let skillDest = "\(homeDirectory)/.claude/skills/lickable"
                if !dryRun {
                    try placeItem(from: skillSource, to: skillDest, mode: mode, fm: fm)
                }
                paths.append(skillDest)

            case .cursor:
                let skillDest = "\(homeDirectory)/.cursor/skills/lickable"
                let ruleDest = "\(homeDirectory)/.cursor/rules/lickable.mdc"
                if !dryRun {
                    try placeItem(from: skillSource, to: skillDest, mode: mode, fm: fm)
                    if fm.fileExists(atPath: rulesSource),
                       let ruleBody = try? String(contentsOfFile: rulesSource, encoding: .utf8) {
                        let mdc = """
                        ---
                        description: Canonical Apple-native SwiftUI design & restraint guardrails (Lickable)
                        globs: ["**/*.swift"]
                        alwaysApply: false
                        ---

                        \(ruleBody)
                        """
                        try fm.createDirectory(
                            at: URL(fileURLWithPath: ruleDest).deletingLastPathComponent(),
                            withIntermediateDirectories: true
                        )
                        try mdc.write(toFile: ruleDest, atomically: true, encoding: .utf8)
                    }
                }
                paths.append(skillDest)
                paths.append(ruleDest)

            case .codex:
                let agentsSkillDest = "\(homeDirectory)/.agents/skills/lickable"
                if !dryRun {
                    try placeItem(from: skillSource, to: agentsSkillDest, mode: mode, fm: fm)
                }
                paths.append(agentsSkillDest)

            case .opencode:
                let skillDest = "\(homeDirectory)/.config/opencode/skills/lickable"
                if !dryRun {
                    try placeItem(from: skillSource, to: skillDest, mode: mode, fm: fm)
                }
                paths.append(skillDest)
            }

            actions.append(HarnessInstallAction(
                harness: harness,
                detected: isDetected,
                status: dryRun ? "planned" : "installed",
                installedPaths: paths,
                notes: mode == .symlink ? "Symlinked from \(stdSource)" : "Copied from \(stdSource)"
            ))
        }

        return InstallReport(
            sourceRoot: stdSource,
            mode: mode,
            dryRun: dryRun,
            actions: actions
        )
    }

    private static func isValidSourceRoot(_ path: String, fm: FileManager) -> Bool {
        fm.fileExists(atPath: "\(path)/skills/lickable/SKILL.md")
    }

    private static func placeItem(from source: String, to destination: String, mode: InstallMode, fm: FileManager) throws {
        let destURL = URL(fileURLWithPath: destination)
        try fm.createDirectory(at: destURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        // Remove existing symlink or Lickable directory cleanly
        var isDir: ObjCBool = false
        let exists = fm.fileExists(atPath: destination, isDirectory: &isDir)
        let isSymlink = (try? fm.attributesOfItem(atPath: destination)[.type] as? FileAttributeType) == .typeSymbolicLink
        if exists || isSymlink {
            try fm.removeItem(atPath: destination)
        }

        switch mode {
        case .symlink:
            try fm.createSymbolicLink(atPath: destination, withDestinationPath: source)
        case .copy:
            try fm.copyItem(atPath: source, toPath: destination)
        }
    }

    private static let antigravityPluginItems: [String] = [
        "plugin.json",
        "skills",
        "rules",
        "assets",
        "LICENSE",
    ]

    private static func copyAntigravityPluginPayload(from sourceRoot: String, to destination: String, fm: FileManager) throws {
        let destURL = URL(fileURLWithPath: destination)
        try fm.createDirectory(at: destURL.deletingLastPathComponent(), withIntermediateDirectories: true)

        var isDir: ObjCBool = false
        let exists = fm.fileExists(atPath: destination, isDirectory: &isDir)
        let isSymlink = (try? fm.attributesOfItem(atPath: destination)[.type] as? FileAttributeType) == .typeSymbolicLink
        if exists || isSymlink {
            try fm.removeItem(atPath: destination)
        }

        try fm.createDirectory(atPath: destination, withIntermediateDirectories: true)
        for item in antigravityPluginItems {
            let src = "\(sourceRoot)/\(item)"
            let dst = "\(destination)/\(item)"
            if fm.fileExists(atPath: src) {
                try fm.copyItem(atPath: src, toPath: dst)
            }
        }
    }
}
