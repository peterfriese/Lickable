import Foundation

public struct XcodeDocsProbe: ToolProbe {
    public let id = "xcode-docs"
    public let displayName = "Xcode Bundled AdditionalDocumentation"
    public let capabilities: Set<ToolCapability> = [.appleDocs]
    public let defaultPriority: [ToolCapability: Int] = [.appleDocs: 100]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        let devDirOutput = await context.processRunner.run(executable: "/usr/bin/xcode-select", arguments: ["-p"])
        guard devDirOutput.succeeded else {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: false,
                capabilities: Array(capabilities),
                priorities: defaultPriority
            )
        }

        let devDir = devDirOutput.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        let devURL = URL(fileURLWithPath: devDir)
        let candidates = [
            devURL.deletingLastPathComponent()
                .appendingPathComponent("PlugIns/IDEIntelligenceChat.framework/Versions/A/Resources/AdditionalDocumentation")
                .standardizedFileURL.path,
            devURL.deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("PlugIns/IDEIntelligenceChat.framework/Versions/A/Resources/AdditionalDocumentation")
                .standardizedFileURL.path,
        ]

        for path in candidates where context.fileSystem.fileExists(atPath: path) {
            let docs = context.fileSystem.listDirectory(atPath: path)
                .filter { $0.hasSuffix(".md") }
                .sorted()
            if !docs.isEmpty {
                return ProbeResult(
                    id: id,
                    displayName: displayName,
                    available: true,
                    via: "local-xcode",
                    path: path,
                    capabilities: Array(capabilities),
                    priorities: defaultPriority,
                    metadata: ["count": "\(docs.count)"],
                    subItems: docs
                )
            }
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
