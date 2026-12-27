import ArgumentParser
import Foundation
import LickableCore
import LickableRules

struct LicksCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "licks",
        abstract: "List composable Lick rule packs, active status, and included rules."
    )

    @Argument(help: "Path to project directory (defaults to current directory).")
    var path: String = "."

    @Flag(name: .long, help: "Emit structured JSON output.")
    var json: Bool = false

    @Option(name: .long, help: "Preview active Licks for an explicit iOS version (e.g., 18.0 or 26.0).")
    var iosVersion: String?

    struct LickSummaryDTO: Codable {
        let id: String
        let name: String
        let description: String
        let active: Bool
        let autoActivation: String
        let rules: [RuleSummaryDTO]
    }

    struct RuleSummaryDTO: Codable {
        let id: String
        let name: String
        let severity: String
        let category: String
        let activeForProject: Bool
    }

    struct LicksOutputDTO: Codable {
        let project: String
        let minIOSVersion: String
        let offlinePosture: String
        let targetsIPhoneDuo: Bool
        let licks: [LickSummaryDTO]
    }

    func run() async throws {
        let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
        var project = ProjectInspector.inspect(path: resolvedPath)
        if let iosVersion, let parsed = SemanticVersion(parsing: iosVersion) {
            project = ProjectContext(
                rootPath: project.rootPath,
                appName: project.appName,
                minIOSVersion: parsed,
                detectedFromBuildFiles: project.detectedFromBuildFiles,
                targetsIPad: project.targetsIPad,
                targetsIPhoneDuo: project.targetsIPhoneDuo,
                offlinePosture: project.offlinePosture,
                platforms: project.platforms,
                productContract: project.productContract,
                brandContract: project.brandContract,
                hasLegacyDesignMD: project.hasLegacyDesignMD,
                config: project.config,
                ignores: project.ignores
            )
        }

        let registry = LickRegistry.default
        let activeIDs = Set(registry.activeLicks(for: project).map { $0.id })

        let dtos = registry.licks.map { lick in
            LickSummaryDTO(
                id: lick.id.rawValue,
                name: lick.name,
                description: lick.description,
                active: activeIDs.contains(lick.id),
                autoActivation: lick.autoActivationDescription,
                rules: lick.rules.map { rule in
                    RuleSummaryDTO(
                        id: rule.id,
                        name: rule.name,
                        severity: rule.defaultSeverity.rawValue,
                        category: rule.category.rawValue,
                        activeForProject: activeIDs.contains(lick.id) && rule.applicability.isApplicable(to: project)
                    )
                } + lick.assetRules.map { assetRule in
                    RuleSummaryDTO(
                        id: assetRule.id,
                        name: assetRule.name,
                        severity: assetRule.severity.rawValue,
                        category: assetRule.category.rawValue,
                        activeForProject: activeIDs.contains(lick.id)
                    )
                }
            )
        }

        let output = LicksOutputDTO(
            project: project.appName,
            minIOSVersion: project.minIOSVersion.description,
            offlinePosture: project.offlinePosture.rawValue,
            targetsIPhoneDuo: project.targetsIPhoneDuo,
            licks: dtos
        )

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(output)
            if let str = String(data: data, encoding: .utf8) {
                print(str)
            }
            return
        }

        print("# Lickable Rule Packs (Licks)")
        print("")
        print("- **Project:** `\(project.appName)` (min iOS `\(project.minIOSVersion)`, offline posture: `\(project.offlinePosture.rawValue)`, iPhone Duo: `\(project.targetsIPhoneDuo)`)")
        print("- **Total rules:** \(registry.totalRuleCount) across \(registry.licks.count) Licks")
        print("")
        for lick in dtos {
            let badge = lick.active ? "[ACTIVE]" : "[INACTIVE]"
            print("## `\(lick.id)` — \(lick.name) \(badge)")
            print("\(lick.description) _(\(lick.autoActivation))_")
            for rule in lick.rules {
                let status = rule.activeForProject ? "✓" : "·"
                print("  \(status) `\(rule.id)` [\(rule.severity)] \(rule.name)")
            }
            print("")
        }
    }
}
