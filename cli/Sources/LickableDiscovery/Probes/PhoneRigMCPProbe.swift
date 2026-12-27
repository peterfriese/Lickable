import Foundation

public struct PhoneRigMCPProbe: ToolProbe {
    public let id = "phonerig"
    public let displayName = "PhoneRig MCP"
    public let capabilities: Set<ToolCapability> = [
        .accessibilityTree,
        .screenshots,
        .uiAutomation,
    ]
    public let defaultPriority: [ToolCapability: Int] = [
        .accessibilityTree: 90,
        .screenshots: 90,
        .uiAutomation: 90,
    ]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        if let configPath = MCPConfigScanner.findServer(matching: ["phonerig"], in: context) {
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

        // Also check Antigravity plugin installation directory for phonerig plugin
        let pluginPath = "\(context.homeDirectory)/.gemini/config/plugins/phonerig"
        if context.fileSystem.fileExists(atPath: pluginPath) {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: true,
                via: "plugin-mcp",
                path: pluginPath,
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
