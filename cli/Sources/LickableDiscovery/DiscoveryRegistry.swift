import Foundation
import LickableCore

public struct DiscoveryReport: Sendable, Equatable, Codable {
    public let probeResults: [ProbeResult]
    public let snapshot: EnvSnapshot

    public init(probeResults: [ProbeResult], snapshot: EnvSnapshot) {
        self.probeResults = probeResults
        self.snapshot = snapshot
    }
}

public struct DiscoveryRegistry: Sendable {
    public let probes: [any ToolProbe]

    public init(probes: [any ToolProbe]) {
        self.probes = probes
    }

    public static var `default`: DiscoveryRegistry {
        DiscoveryRegistry(probes: [
            XcodeProbe(),
            XcodeDocsProbe(),
            SimctlProbe(),
            FlowDeckProbe(),
            RocketSimProbe(),
            PhoneRigMCPProbe(),
            XcodeMCPProbe(),
            SosumiProbe(),
            AppleSkillsProbe(),
            SwiftLintersProbe(),
        ])
    }

    public func loadCustomProbes(in context: DiscoveryContext) -> [any ToolProbe] {
        let candidatePaths = [
            "\(context.homeDirectory)/.config/lickable/probes.json",
            "\(context.projectRoot)/.lickable/probes.json",
        ]
        var custom: [any ToolProbe] = []
        for path in candidatePaths {
            guard let text = context.fileSystem.readFile(atPath: path),
                  let data = text.data(using: .utf8),
                  let file = try? JSONDecoder().decode(DeclarativeProbeFile.self, from: data) else {
                continue
            }
            custom.append(contentsOf: file.probes.map { DeclarativeToolProbe(definition: $0) })
        }
        return custom
    }

    public func runAll(
        in context: DiscoveryContext,
        projectContext: ProjectContext? = nil,
        includeCustomProbes: Bool = true
    ) async -> DiscoveryReport {
        var allProbes = probes
        if includeCustomProbes {
            allProbes.append(contentsOf: loadCustomProbes(in: context))
        }

        let results: [ProbeResult] = await withTaskGroup(of: ProbeResult.self) { group in
            for probe in allProbes {
                group.addTask {
                    await probe.probe(in: context)
                }
            }
            var collected: [ProbeResult] = []
            for await result in group {
                collected.append(result)
            }
            return collected.sorted { $0.id < $1.id }
        }

        let resolvedProject = projectContext ?? ProjectInspector.inspect(path: context.projectRoot)
        let snapshot = buildSnapshot(results: results, project: resolvedProject)
        return DiscoveryReport(probeResults: results, snapshot: snapshot)
    }

    private func buildSnapshot(results: [ProbeResult], project: ProjectContext) -> EnvSnapshot {
        let byID = Dictionary(uniqueKeysWithValues: results.map { ($0.id, $0) })

        let xcodeProbe = byID["xcode"]
        let xcodeDocsProbe = byID["xcode-docs"]
        let xcodeInfo = XcodeEnvInfo(
            version: xcodeProbe?.version,
            build: xcodeProbe?.metadata["build"],
            developerDir: xcodeProbe?.path,
            additionalDocsPath: xcodeDocsProbe?.path,
            additionalDocsCount: xcodeDocsProbe?.subItems.count ?? 0
        )

        let simProbe = byID["simctl"]
        let watchRuntimes = simProbe?.metadata["watchOSRuntimes"]?
            .split(separator: ",").map(String.init) ?? []
        let visionRuntimes = simProbe?.metadata["visionOSRuntimes"]?
            .split(separator: ",").map(String.init) ?? []
        let simInfo = SimulatorsEnvInfo(
            compactIPhone: simProbe?.metadata["compactIPhone"].flatMap { $0.isEmpty ? nil : $0 },
            iPad: simProbe?.metadata["iPad"].flatMap { $0.isEmpty ? nil : $0 },
            iPhoneDuo: simProbe?.metadata["iPhoneDuo"].flatMap { $0.isEmpty ? nil : $0 },
            appleWatch: simProbe?.metadata["appleWatch"].flatMap { $0.isEmpty ? nil : $0 },
            visionPro: simProbe?.metadata["visionPro"].flatMap { $0.isEmpty ? nil : $0 },
            iosRuntimes: simProbe?.subItems ?? [],
            watchOSRuntimes: watchRuntimes,
            visionOSRuntimes: visionRuntimes
        )

        let skills = byID["apple-skills"]?.subItems ?? []

        var tools: [String: ToolEnvStatus] = [:]
        for result in results where result.id != "apple-skills" {
            tools[result.id] = ToolEnvStatus(
                available: result.available,
                via: result.via,
                path: result.path,
                version: result.version,
                details: result.metadata.isEmpty ? nil : result.metadata
            )
        }

        func adapters(for capability: ToolCapability, fallback: [String] = []) -> [String] {
            var ranked = results
                .filter { $0.available && $0.capabilities.contains(capability) }
                .sorted { lhs, rhs in
                    let lp = lhs.priority(for: capability)
                    let rp = rhs.priority(for: capability)
                    if lp != rp { return lp > rp }
                    return lhs.id < rhs.id
                }
                .map { $0.id }
            for item in fallback where !ranked.contains(item) {
                ranked.append(item)
            }
            return ranked
        }

        let routing = AdapterRouting(
            buildAndRun: adapters(for: .buildAndRun),
            simulatorLifecycle: adapters(for: .simulatorLifecycle),
            accessibilityTree: adapters(for: .accessibilityTree),
            screenshots: adapters(for: .screenshots),
            uiAutomation: adapters(for: .uiAutomation),
            appleDocs: adapters(for: .appleDocs, fallback: ["apple-md-endpoints"]),
            linting: adapters(for: .linting)
        )

        return EnvSnapshot(
            xcode: xcodeInfo,
            project: ProjectEnvInfo(from: project),
            adapters: routing,
            tools: tools,
            cooperatingSkills: skills,
            simulators: simInfo
        )
    }
}
