import Foundation

public struct AppleSkillsProbe: ToolProbe {
    public let id = "apple-skills"
    public let displayName = "Cooperating Apple & SwiftUI Skills"
    public let capabilities: Set<ToolCapability> = [.appleDocs]
    public let defaultPriority: [ToolCapability: Int] = [.appleDocs: 95]

    public static let knownCooperatingSkills: Set<String> = [
        "swiftui-specialist",
        "swiftui-whats-new-27",
        "swiftui-liquid-glass",
        "swiftui-iphone-duo",
        "swiftui-pro",
        "swift-concurrency-pro",
        "app-resizability",
        "app-intents-specialist",
        "app-intents-whats-new-27",
        "photokit",
        "building-document-based-swiftui-applications",
        "flowdeck",
        "rocketsim",
        "sosumi",
    ]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        let home = context.homeDirectory
        let searchRoots = [
            "\(home)/.agents/skills",
            "\(home)/.claude/skills",
            "\(home)/.gemini/config/skills",
            "\(home)/Library/Developer/Xcode/CodingAssistant/Skills",
        ]

        var discovered: Set<String> = []
        for root in searchRoots {
            let entries = context.fileSystem.listDirectory(atPath: root)
            for entry in entries where Self.knownCooperatingSkills.contains(entry) {
                if context.fileSystem.fileExists(atPath: "\(root)/\(entry)/SKILL.md") {
                    discovered.insert(entry)
                }
            }
        }

        // Also inspect plugin-bundled skills under ~/.gemini/config/plugins/*/skills/*
        let pluginsRoot = "\(home)/.gemini/config/plugins"
        for plugin in context.fileSystem.listDirectory(atPath: pluginsRoot) {
            let skillsDir = "\(pluginsRoot)/\(plugin)/skills"
            for skill in context.fileSystem.listDirectory(atPath: skillsDir)
            where Self.knownCooperatingSkills.contains(skill) {
                if context.fileSystem.fileExists(atPath: "\(skillsDir)/\(skill)/SKILL.md") {
                    discovered.insert(skill)
                }
            }
        }

        let sorted = discovered.sorted()
        return ProbeResult(
            id: id,
            displayName: displayName,
            available: !sorted.isEmpty,
            via: sorted.isEmpty ? nil : "skills",
            capabilities: Array(capabilities),
            priorities: defaultPriority,
            metadata: ["count": "\(sorted.count)"],
            subItems: sorted
        )
    }
}
