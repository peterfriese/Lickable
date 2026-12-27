import Foundation

public struct RocketSimProbe: ToolProbe {
    public let id = "rocketsim"
    public let displayName = "RocketSim CLI"
    public let capabilities: Set<ToolCapability> = [
        .accessibilityTree,
        .uiAutomation,
        .screenshots,
    ]
    public let defaultPriority: [ToolCapability: Int] = [
        .accessibilityTree: 100,
        .uiAutomation: 100,
        .screenshots: 85,
    ]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        guard let path = await context.processRunner.which("rocketsim") else {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: false,
                capabilities: Array(capabilities),
                priorities: defaultPriority
            )
        }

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
}
