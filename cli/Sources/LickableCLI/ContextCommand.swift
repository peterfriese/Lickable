import ArgumentParser
import Foundation
import LickableCore
import LickableDiscovery
import LickableRules

struct ContextCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "context",
        abstract: "Emit a token-efficient project & tool summary for AI coding agent sessions."
    )

    @Argument(help: "Path to project directory (defaults to current directory).")
    var path: String = "."

    @Option(name: .long, help: "Output format: markdown or json.")
    var format: String = "markdown"

    struct ContextPayload: Codable {
        let appName: String
        let minIOSVersion: String
        let liquidGlassEnabled: Bool
        let targetsIPad: Bool
        let targetsIPhoneDuo: Bool
        let platforms: [String]
        let offlinePosture: String
        let activeLicks: [String]
        let signatureMoments: [SignatureMoment]
        let cupertinoNeighbors: [String]
        let soul: String?
        let soulName: String?
        let soulLineage: String?
        let soulFilePath: String?
        let soulBlend: [SoulBlendEntry]
        let accentColor: String?
        let typographyDesign: String?
        let hasProductContract: Bool
        let hasBrandContract: Bool
        let hasLegacyDesignMD: Bool
        let ignoreCount: Int
        let adapters: AdapterRouting
        let xcodeDocsPath: String?
        let cooperatingSkills: [String]
    }

    func run() async throws {
        guard format == "markdown" || format == "json" else {
            throw ValidationError("--format must be 'markdown' or 'json'.")
        }

        let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
        let project = ProjectInspector.inspect(path: resolvedPath)
        let activeLicks = LickRegistry.default.activeLicks(for: project).map { $0.id.rawValue }
        let discovery = await DiscoveryRegistry.default.runAll(
            in: DiscoveryContext(projectRoot: project.rootPath),
            projectContext: project
        )

        let resolvedSoul: SoulDefinition?
        if let declaredSoul = project.brandContract?.soul,
           declaredSoul.lowercased() != "pure" {
            resolvedSoul = SoulCatalog.resolve(id: declaredSoul, projectRoot: project.rootPath)
        } else {
            resolvedSoul = nil
        }

        let payload = ContextPayload(
            appName: project.appName,
            minIOSVersion: project.minIOSVersion.description,
            liquidGlassEnabled: project.liquidGlassEnabled,
            targetsIPad: project.targetsIPad,
            targetsIPhoneDuo: project.targetsIPhoneDuo,
            platforms: project.platforms.map { $0.rawValue },
            offlinePosture: project.offlinePosture.rawValue,
            activeLicks: activeLicks,
            signatureMoments: project.brandContract?.signatureMoments ?? [],
            cupertinoNeighbors: project.brandContract?.cupertinoNeighbors ?? [],
            soul: project.brandContract?.soul,
            soulName: resolvedSoul?.name,
            soulLineage: resolvedSoul?.lineage,
            soulFilePath: resolvedSoul?.filePath,
            soulBlend: project.brandContract?.soulBlend ?? [],
            accentColor: project.brandContract?.accentColor,
            typographyDesign: project.brandContract?.typographyDesign,
            hasProductContract: project.productContract != nil,
            hasBrandContract: project.brandContract != nil,
            hasLegacyDesignMD: project.hasLegacyDesignMD,
            ignoreCount: project.ignores.ignores.count,
            adapters: discovery.snapshot.adapters,
            xcodeDocsPath: discovery.snapshot.xcode.additionalDocsPath,
            cooperatingSkills: discovery.snapshot.cooperatingSkills
        )

        if format == "json" {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(payload)
            if let str = String(data: data, encoding: .utf8) { print(str) }
            return
        }

        print("# Lickable Context — \(payload.appName)")
        print("")
        print("- **Targets:** iOS `\(payload.minIOSVersion)+` · Platforms: \(payload.platforms.map { "`\($0)`" }.joined(separator: ", ")) · Liquid Glass: `\(payload.liquidGlassEnabled ? "on" : "off")` · iPad: `\(payload.targetsIPad)` · iPhone Duo: `\(payload.targetsIPhoneDuo)`")
        print("- **Connectivity Posture:** `\(payload.offlinePosture)`")
        print("- **Active Licks:** \(payload.activeLicks.map { "`\($0)`" }.joined(separator: ", "))")
        print("- **Contracts:** PRODUCT.md (`\(payload.hasProductContract ? "present" : "missing")`) · BRAND.md (`\(payload.hasBrandContract ? "present" : "missing")`) · Ignores: `\(payload.ignoreCount)`\(payload.hasLegacyDesignMD ? " · ⚠️ legacy DESIGN.md" : "")")
        if !payload.cupertinoNeighbors.isEmpty {
            print("- **Cupertino Neighbors:** \(payload.cupertinoNeighbors.joined(separator: ", "))")
        }
        if let soulID = payload.soul, !soulID.isEmpty {
            var soulSummary = "`\(soulID)`"
            if let name = payload.soulName {
                soulSummary += " (**\(name)**)"
            }
            if !payload.soulBlend.isEmpty {
                let blendDesc = payload.soulBlend.map { "`\($0.id)` (\(Int(($0.weight * 100).rounded()))%)" }.joined(separator: ", ")
                soulSummary += " + blend \(blendDesc)"
            }
            if let path = payload.soulFilePath {
                soulSummary += " · `\(path)`"
            }
            print("- **Design Soul:** \(soulSummary)")
        }
        if let accent = payload.accentColor {
            print("- **Brand Tokens:** Accent `\(accent)` · Typography `\(payload.typographyDesign ?? "default")`")
        }
        if !payload.signatureMoments.isEmpty {
            print("- **Signature Moments:**")
            for m in payload.signatureMoments {
                print("  - `\(m.id)` (**\(m.name)**, owner: `\(m.owner)`): \(m.rationale)")
            }
        }
        print("- **Adapters:** Build=`\(payload.adapters.buildAndRun.first ?? "none")` · AX=`\(payload.adapters.accessibilityTree.first ?? "inspector")` · Screenshots=`\(payload.adapters.screenshots.first ?? "none")` · Docs=`\(payload.adapters.appleDocs.first ?? "apple-md-endpoints")`")
        if let docs = payload.xcodeDocsPath {
            print("- **Local Xcode Docs:** `\(docs)`")
        }
        if !payload.cooperatingSkills.isEmpty {
            print("- **Cooperating Skills:** \(payload.cooperatingSkills.joined(separator: ", "))")
        }
    }
}
