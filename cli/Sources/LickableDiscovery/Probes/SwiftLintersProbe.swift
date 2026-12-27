import Foundation

public struct SwiftLintersProbe: ToolProbe {
    public let id = "swift-linters"
    public let displayName = "Swift Linters & Formatters"
    public let capabilities: Set<ToolCapability> = [.linting]
    public let defaultPriority: [ToolCapability: Int] = [.linting: 80]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        let candidates = ["swiftlint", "swiftformat", "periphery"]
        var found: [String] = []
        var metadata: [String: String] = [:]

        for tool in candidates {
            if let path = await context.processRunner.which(tool) {
                found.append(tool)
                metadata[tool] = path
            }
        }

        return ProbeResult(
            id: id,
            displayName: displayName,
            available: !found.isEmpty,
            via: found.isEmpty ? nil : "cli",
            capabilities: Array(capabilities),
            priorities: defaultPriority,
            metadata: metadata,
            subItems: found
        )
    }
}
