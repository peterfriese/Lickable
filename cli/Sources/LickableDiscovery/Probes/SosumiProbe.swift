import Foundation

public struct SosumiProbe: ToolProbe {
    public let id = "sosumi"
    public let displayName = "Sosumi (Apple Docs & WWDC)"
    public let capabilities: Set<ToolCapability> = [.appleDocs]
    public let defaultPriority: [ToolCapability: Int] = [.appleDocs: 85]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        if let path = await context.processRunner.which("sosumi") {
            let verOut = await context.processRunner.run(executable: path, arguments: ["--version"])
            let version = verOut.succeeded
                ? verOut.stdout.components(separatedBy: .newlines).first?.trimmingCharacters(in: .whitespacesAndNewlines)
                : nil
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: true,
                via: "cli",
                path: path,
                version: version?.isEmpty == true ? nil : version,
                capabilities: Array(capabilities),
                priorities: defaultPriority
            )
        }

        if let mcpPath = MCPConfigScanner.findServer(matching: ["sosumi"], in: context) {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: true,
                via: "mcp",
                path: mcpPath,
                capabilities: Array(capabilities),
                priorities: defaultPriority
            )
        }

        let skillPaths = [
            "\(context.homeDirectory)/.agents/skills/sosumi/SKILL.md",
            "\(context.homeDirectory)/.claude/skills/sosumi/SKILL.md",
        ]
        if let skillPath = skillPaths.first(where: { context.fileSystem.fileExists(atPath: $0) }) {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: true,
                via: "skill",
                path: skillPath,
                capabilities: Array(capabilities),
                priorities: defaultPriority
            )
        }

        return ProbeResult(
            id: id,
            displayName: displayName,
            available: false,
            capabilities: Array(capabilities),
            priorities: defaultPriority
        )
    }
}
