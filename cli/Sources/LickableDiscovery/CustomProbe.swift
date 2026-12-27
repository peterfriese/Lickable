import Foundation

public struct DeclarativeProbeDefinition: Sendable, Codable, Equatable {
    public var id: String
    public var displayName: String
    public var command: String?
    public var versionArgs: [String]?
    public var mcpKeywords: [String]?
    public var capabilities: [ToolCapability]
    public var priority: Int?

    public init(
        id: String,
        displayName: String,
        command: String? = nil,
        versionArgs: [String]? = nil,
        mcpKeywords: [String]? = nil,
        capabilities: [ToolCapability] = [],
        priority: Int? = nil
    ) {
        self.id = id
        self.displayName = displayName
        self.command = command
        self.versionArgs = versionArgs
        self.mcpKeywords = mcpKeywords
        self.capabilities = capabilities
        self.priority = priority
    }
}

public struct DeclarativeProbeFile: Sendable, Codable, Equatable {
    public var probes: [DeclarativeProbeDefinition]

    public init(probes: [DeclarativeProbeDefinition] = []) {
        self.probes = probes
    }
}

public struct DeclarativeToolProbe: ToolProbe {
    public let definition: DeclarativeProbeDefinition

    public var id: String { definition.id }
    public var displayName: String { definition.displayName }
    public var capabilities: Set<ToolCapability> { Set(definition.capabilities) }
    public var defaultPriority: [ToolCapability: Int] {
        let p = definition.priority ?? 60
        return Dictionary(uniqueKeysWithValues: definition.capabilities.map { ($0, p) })
    }

    public init(definition: DeclarativeProbeDefinition) {
        self.definition = definition
    }

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        if let command = definition.command, let path = await context.processRunner.which(command) {
            var version: String?
            if let args = definition.versionArgs {
                let output = await context.processRunner.run(executable: path, arguments: args)
                if output.succeeded {
                    let firstLine = output.stdout
                        .components(separatedBy: .newlines)
                        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                        .first { !$0.isEmpty }
                    version = firstLine
                }
            }
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: true,
                via: "cli",
                path: path,
                version: version,
                capabilities: definition.capabilities,
                priorities: defaultPriority
            )
        }

        if let keywords = definition.mcpKeywords,
           let configPath = MCPConfigScanner.findServer(matching: keywords, in: context) {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: true,
                via: "mcp",
                path: configPath,
                capabilities: definition.capabilities,
                priorities: defaultPriority
            )
        }

        return ProbeResult(
            id: id,
            displayName: displayName,
            available: false,
            capabilities: definition.capabilities,
            priorities: defaultPriority
        )
    }
}
