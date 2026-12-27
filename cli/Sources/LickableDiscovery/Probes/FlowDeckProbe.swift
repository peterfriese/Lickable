import Foundation

public struct FlowDeckProbe: ToolProbe {
    public let id = "flowdeck"
    public let displayName = "FlowDeck CLI"
    public let capabilities: Set<ToolCapability> = [
        .buildAndRun,
        .simulatorLifecycle,
        .screenshots,
        .accessibilityTree,
        .uiAutomation,
    ]
    public let defaultPriority: [ToolCapability: Int] = [
        .buildAndRun: 100,
        .simulatorLifecycle: 100,
        .screenshots: 100,
        .accessibilityTree: 80,
        .uiAutomation: 85,
    ]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        guard let path = await context.processRunner.which("flowdeck") else {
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
