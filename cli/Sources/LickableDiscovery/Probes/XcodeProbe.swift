import Foundation

public struct XcodeProbe: ToolProbe {
    public let id = "xcode"
    public let displayName = "Xcode & xcodebuild"
    public let capabilities: Set<ToolCapability> = [.buildAndRun]
    public let defaultPriority: [ToolCapability: Int] = [.buildAndRun: 50]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        let devDirOutput = await context.processRunner.run(executable: "/usr/bin/xcode-select", arguments: ["-p"])
        let devDir = devDirOutput.succeeded
            ? devDirOutput.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
            : nil

        let versionOutput = await context.processRunner.run(executable: "/usr/bin/xcodebuild", arguments: ["-version"])
        guard versionOutput.succeeded else {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: false,
                path: devDir,
                capabilities: Array(capabilities),
                priorities: defaultPriority
            )
        }

        let lines = versionOutput.stdout
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var version: String?
        var build: String?
        for line in lines {
            if line.hasPrefix("Xcode ") {
                version = String(line.dropFirst("Xcode ".count))
            } else if line.hasPrefix("Build version ") {
                build = String(line.dropFirst("Build version ".count))
            }
        }

        var metadata: [String: String] = [:]
        if let build { metadata["build"] = build }

        return ProbeResult(
            id: id,
            displayName: displayName,
            available: true,
            via: "cli",
            path: devDir,
            version: version,
            capabilities: Array(capabilities),
            priorities: defaultPriority,
            metadata: metadata
        )
    }
}
