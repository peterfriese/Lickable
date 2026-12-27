import ArgumentParser
import Foundation
import LickableCore
import LickableDiscovery

struct DoctorCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "doctor",
        abstract: "Probe Xcode, Simulators, FlowDeck, RocketSim, PhoneRig, Sosumi, Apple docs, and cooperating skills."
    )

    @Argument(help: "Path to project directory (defaults to current directory).")
    var path: String = "."

    @Flag(name: .long, help: "Emit machine-readable JSON (.lickable/env.json schema).")
    var json: Bool = false

    @Flag(name: .long, help: "Write discovered snapshot to .lickable/env.json (and add it to .gitignore).")
    var writeEnv: Bool = false

    func run() async throws {
        let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
        let project = ProjectInspector.inspect(path: resolvedPath)
        let context = DiscoveryContext(projectRoot: project.rootPath)
        let report = await DiscoveryRegistry.default.runAll(in: context, projectContext: project)

        if writeEnv {
            try EnvCache.save(report.snapshot, to: project.rootPath, ensureGitignore: true)
        }

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(report.snapshot)
            if let str = String(data: data, encoding: .utf8) {
                print(str)
            }
            return
        }

        let snap = report.snapshot
        print("# Lickable Doctor (`v\(LickableVersion.current)`)")
        print("")
        print("## Project")
        print("- **App:** `\(snap.project.appName)`")
        print("- **Min iOS:** `\(snap.project.minIOSVersion)` (Liquid Glass: `\(snap.project.liquidGlassEnabled ? "enabled" : "gated off")`)")
        print("- **Platforms:** \(snap.project.platforms.joined(separator: ", ")) · iPad=`\(snap.project.targetsIPad)`, iPhone Duo=`\(snap.project.targetsIPhoneDuo)`, Offline Posture=`\(snap.project.offlinePosture)`")
        print("- **Contracts:** PRODUCT.md=`\(snap.project.hasProductContract ? "yes" : "missing")`, BRAND.md=`\(snap.project.hasBrandContract ? "yes" : "missing")`\(snap.project.hasLegacyDesignMD ? " ⚠️ legacy DESIGN.md detected" : "")")
        print("")
        print("## Xcode & Apple Docs")
        print("- **Xcode:** \(snap.xcode.version ?? "not found") \(snap.xcode.build.map { "(\($0))" } ?? "")")
        if let devDir = snap.xcode.developerDir {
            print("- **Developer Dir:** `\(devDir)`")
        }
        if let docsPath = snap.xcode.additionalDocsPath {
            print("- **AdditionalDocumentation:** \(snap.xcode.additionalDocsCount) guides at `\(docsPath)`")
        } else {
            print("- **AdditionalDocumentation:** not found")
        }
        print("")
        print("## Simulators")
        print("- **Compact iPhone:** \(snap.simulators.compactIPhone ?? "none")")
        print("- **iPad:** \(snap.simulators.iPad ?? "none")")
        print("- **iPhone Duo:** \(snap.simulators.iPhoneDuo ?? "none")")
        if let watch = snap.simulators.appleWatch {
            print("- **Apple Watch:** \(watch)")
        }
        if let vision = snap.simulators.visionPro {
            print("- **Apple Vision Pro:** \(vision)")
        }
        if !snap.simulators.iosRuntimes.isEmpty {
            print("- **iOS Runtimes:** \(snap.simulators.iosRuntimes.joined(separator: ", "))")
        }
        if !snap.simulators.watchOSRuntimes.isEmpty {
            print("- **watchOS Runtimes:** \(snap.simulators.watchOSRuntimes.joined(separator: ", "))")
        }
        if !snap.simulators.visionOSRuntimes.isEmpty {
            print("- **visionOS Runtimes:** \(snap.simulators.visionOSRuntimes.joined(separator: ", "))")
        }
        print("")
        print("## Discovered Tools")
        for result in report.probeResults {
            let icon = result.available ? "✓" : "✗"
            let extra = [result.via, result.version].compactMap { $0 }.joined(separator: " · ")
            let suffix = extra.isEmpty ? "" : " (\(extra))"
            print("- \(icon) **\(result.displayName)** (`\(result.id)`)\(suffix)")
        }
        print("")
        print("## Cooperating Apple Skills (\(snap.cooperatingSkills.count))")
        if snap.cooperatingSkills.isEmpty {
            print("- None detected")
        } else {
            print("- \(snap.cooperatingSkills.map { "`\($0)`" }.joined(separator: ", "))")
        }
        print("")
        print("## Capability-Ordered Adapters")
        print("- **Build & Run:** \(snap.adapters.buildAndRun.joined(separator: " → "))")
        print("- **Simulator Lifecycle:** \(snap.adapters.simulatorLifecycle.joined(separator: " → "))")
        print("- **Accessibility Tree:** \(snap.adapters.accessibilityTree.isEmpty ? "Xcode Accessibility Inspector" : snap.adapters.accessibilityTree.joined(separator: " → "))")
        print("- **Screenshots:** \(snap.adapters.screenshots.joined(separator: " → "))")
        print("- **Apple Docs:** \(snap.adapters.appleDocs.joined(separator: " → "))")
        if writeEnv {
            print("")
            print("Wrote `.lickable/env.json`.")
        }
    }
}
