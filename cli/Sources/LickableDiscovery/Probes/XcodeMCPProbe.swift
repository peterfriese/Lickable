import Foundation

public struct XcodeMCPProbe: ToolProbe {
    public let id = "xcode-mcp"
    public let displayName = "Xcode MCP Bridge"
    public let capabilities: Set<ToolCapability> = [.buildAndRun, .appleDocs]
    public let defaultPriority: [ToolCapability: Int] = [
        .buildAndRun: 70,
        .appleDocs: 75,
    ]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        if let configPath = MCPConfigScanner.findServer(matching: ["mcpbridge", "xcode"], in: context) {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: true,
                via: "mcp",
                path: configPath,
                capabilities: Array(capabilities),
                priorities: defaultPriority
            )
        }

        let bridgeCheck = await context.processRunner.run(executable: "/usr/bin/xcrun", arguments: ["--find", "mcpbridge"])
        if bridgeCheck.succeeded {
            let path = bridgeCheck.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: true,
                via: "xcrun-bridge",
                path: path.isEmpty ? nil : path,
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
