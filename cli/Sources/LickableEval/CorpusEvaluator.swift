import Foundation
import LickableCore
import LickableRules

public enum CorpusEvaluator {
    public static func evaluate(
        corpusRoot: String,
        split: EvalSplit = .train,
        engine: RuleEngine = RuleEngine()
    ) async -> CorpusEvalReport {
        let rootURL = URL(fileURLWithPath: corpusRoot).resolvingSymlinksInPath().standardizedFileURL
        let splitDirs: [(name: String, url: URL)]
        switch split {
        case .train:
            splitDirs = [("train", rootURL.appendingPathComponent("train"))]
        case .holdout:
            splitDirs = [("holdout", rootURL.appendingPathComponent("holdout"))]
        case .all:
            splitDirs = [
                ("train", rootURL.appendingPathComponent("train")),
                ("holdout", rootURL.appendingPathComponent("holdout")),
            ]
        }

        let discovered = discoverManifests(in: splitDirs, rootURL: rootURL)
        var outcomes: [CaseEvalOutcome] = []

        for entry in discovered {
            let outcome = await evaluateCase(entry: entry, engine: engine)
            outcomes.append(outcome)
        }

        outcomes.sort { lhs, rhs in
            if lhs.split != rhs.split { return lhs.split < rhs.split }
            return lhs.caseID < rhs.caseID
        }

        var ruleTP: [String: Int] = [:]
        var ruleFP: [String: Int] = [:]
        var ruleFN: [String: Int] = [:]
        var allRuleIDs: Set<String> = []

        for outcome in outcomes {
            for r in outcome.truePositives {
                ruleTP[r, default: 0] += 1
                allRuleIDs.insert(r)
            }
            for r in outcome.falsePositives {
                ruleFP[r, default: 0] += 1
                allRuleIDs.insert(r)
            }
            for r in outcome.falseNegatives {
                ruleFN[r, default: 0] += 1
                allRuleIDs.insert(r)
            }
        }

        let ruleMetrics = allRuleIDs.sorted().map { ruleID in
            RuleConfusionMetrics(
                ruleID: ruleID,
                tp: ruleTP[ruleID, default: 0],
                fp: ruleFP[ruleID, default: 0],
                fn: ruleFN[ruleID, default: 0]
            )
        }

        let totalTP = ruleMetrics.reduce(0) { $0 + $1.tp }
        let totalFP = ruleMetrics.reduce(0) { $0 + $1.fp }
        let totalFN = ruleMetrics.reduce(0) { $0 + $1.fn }

        let microP = (totalTP + totalFP) > 0 ? Double(totalTP) / Double(totalTP + totalFP) : 1.0
        let microR = (totalTP + totalFN) > 0 ? Double(totalTP) / Double(totalTP + totalFN) : 1.0
        let microF1 = (microP + microR) > 0 ? (2.0 * microP * microR) / (microP + microR) : 0.0

        let macroP: Double
        let macroR: Double
        let macroF1: Double
        if ruleMetrics.isEmpty {
            macroP = 1.0
            macroR = 1.0
            macroF1 = 1.0
        } else {
            macroP = ruleMetrics.reduce(0.0) { $0 + $1.precision } / Double(ruleMetrics.count)
            macroR = ruleMetrics.reduce(0.0) { $0 + $1.recall } / Double(ruleMetrics.count)
            macroF1 = ruleMetrics.reduce(0.0) { $0 + $1.f1 } / Double(ruleMetrics.count)
        }

        let positiveCases = outcomes.filter { $0.kind == .astPositive }.count
        let negativeCases = outcomes.filter { $0.kind == .astNegative }.count
        let contrastCasesList = outcomes.filter { $0.kind == .contrast || $0.contrastPassed != nil }
        let contrastCasesPassed = contrastCasesList.filter { $0.contrastPassed == true }.count
        let contrastAccuracy = contrastCasesList.isEmpty ? 1.0 : Double(contrastCasesPassed) / Double(contrastCasesList.count)

        let cleanCases = outcomes.filter { $0.kind == .astNegative && $0.expectedRuleIDs.isEmpty }
        let cleanCasesPassed = cleanCases.filter { $0.falsePositives.isEmpty }.count
        let cleanAppFPR = cleanCases.isEmpty ? 0.0 : Double(cleanCases.count - cleanCasesPassed) / Double(cleanCases.count)

        let passedCases = outcomes.filter { $0.passed }.count

        return CorpusEvalReport(
            corpusRoot: rootURL.path,
            split: split,
            totalCases: outcomes.count,
            passedCases: passedCases,
            positiveCases: positiveCases,
            negativeCases: negativeCases,
            contrastCases: contrastCasesList.count,
            cleanCasesTotal: cleanCases.count,
            cleanCasesPassed: cleanCasesPassed,
            cleanAppFPR: cleanAppFPR,
            macroPrecision: macroP,
            macroRecall: macroR,
            macroF1: macroF1,
            microPrecision: microP,
            microRecall: microR,
            microF1: microF1,
            contrastAccuracy: contrastAccuracy,
            rulesCovered: ruleMetrics.count,
            totalRegisteredRules: engine.registry.totalRuleCount,
            ruleMetrics: ruleMetrics,
            caseOutcomes: outcomes
        )
    }

    private struct DiscoveredCase {
        let split: String
        let caseDirURL: URL
        let relativePath: String
        let manifest: EvalCaseManifest
    }

    private static func discoverManifests(
        in splitDirs: [(name: String, url: URL)],
        rootURL: URL
    ) -> [DiscoveredCase] {
        let fm = FileManager.default
        let decoder = JSONDecoder()
        var results: [DiscoveredCase] = []

        for (splitName, dirURL) in splitDirs {
            guard fm.fileExists(atPath: dirURL.path) else { continue }
            guard let enumerator = fm.enumerator(
                at: dirURL,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            while let item = enumerator.nextObject() as? URL {
                if item.lastPathComponent == ".build" || item.lastPathComponent == "DerivedData" {
                    enumerator.skipDescendants()
                    continue
                }
                guard item.lastPathComponent == "case.json" else { continue }
                guard let data = try? Data(contentsOf: item),
                      let manifest = try? decoder.decode(EvalCaseManifest.self, from: data) else {
                    continue
                }
                let caseDir = item.deletingLastPathComponent().resolvingSymlinksInPath().standardizedFileURL
                let rel = makeRelative(caseDir.path, to: rootURL.path)
                results.append(DiscoveredCase(split: splitName, caseDirURL: caseDir, relativePath: rel, manifest: manifest))
            }
        }
        return results
    }

    private static func evaluateCase(entry: DiscoveredCase, engine: RuleEngine) async -> CaseEvalOutcome {
        let manifest = entry.manifest
        let baseProject = ProjectInspector.inspect(path: entry.caseDirURL.path)

        let minIOS = manifest.minIOSVersion.flatMap { SemanticVersion(parsing: $0) } ?? baseProject.minIOSVersion
        let posture = manifest.offlinePosture.map { OfflinePosture(parsing: $0) } ?? baseProject.offlinePosture
        let platforms: [PlatformTarget]
        if let rawPlatforms = manifest.platforms, !rawPlatforms.isEmpty {
            platforms = rawPlatforms.compactMap { PlatformTarget(rawValue: $0.lowercased()) }
        } else {
            platforms = baseProject.platforms
        }

        let project = ProjectContext(
            rootPath: baseProject.rootPath,
            appName: baseProject.appName,
            minIOSVersion: minIOS,
            detectedFromBuildFiles: baseProject.detectedFromBuildFiles,
            targetsIPad: manifest.targetsIPad ?? baseProject.targetsIPad,
            targetsIPhoneDuo: manifest.targetsIPhoneDuo ?? baseProject.targetsIPhoneDuo,
            offlinePosture: posture,
            platforms: platforms.isEmpty ? [.ios] : platforms,
            productContract: baseProject.productContract,
            brandContract: baseProject.brandContract,
            hasLegacyDesignMD: baseProject.hasLegacyDesignMD,
            config: baseProject.config,
            ignores: baseProject.ignores
        )

        let report = await engine.scan(
            targetPath: entry.caseDirURL.path,
            project: project,
            options: ScanOptions(
                minSeverity: .info,
                includeTests: false,
                includePreviews: manifest.includePreviews ?? false,
                applyIgnores: true
            )
        )

        let expectedSet = Set(manifest.expectedRuleIDs.map { $0.uppercased() })
        let forbiddenSet = Set(manifest.forbiddenRuleIDs.map { $0.uppercased() })
        let detectedSet = Set(report.findings.map { $0.ruleID.uppercased() })

        let tp = expectedSet.intersection(detectedSet).sorted()
        let fn = expectedSet.subtracting(detectedSet).sorted()

        var fpSet: Set<String> = detectedSet.intersection(forbiddenSet)
        if manifest.kind == .astNegative && expectedSet.isEmpty && forbiddenSet.isEmpty {
            fpSet.formUnion(detectedSet)
        } else if manifest.exactMatch == true {
            fpSet.formUnion(detectedSet.subtracting(expectedSet))
        }
        let fp = fpSet.sorted()

        var contrastPassed: Bool? = nil
        var contrastDetail: String? = nil
        if manifest.kind == .contrast || manifest.expectedContrastFailures != nil || manifest.expectedMissingDarkVariants != nil {
            let cReport = AssetContrastEngine.audit(targetPath: entry.caseDirURL.path)
            var ok = true
            var notes: [String] = []
            if let expFail = manifest.expectedContrastFailures {
                if cReport.failingChecks != expFail {
                    ok = false
                    notes.append("failingChecks=\(cReport.failingChecks) (expected \(expFail))")
                }
            }
            if let expDark = manifest.expectedMissingDarkVariants {
                if cReport.missingDarkVariants != expDark {
                    ok = false
                    notes.append("missingDarkVariants=\(cReport.missingDarkVariants) (expected \(expDark))")
                }
            }
            contrastPassed = ok
            contrastDetail = notes.isEmpty
                ? "OK (failingChecks=\(cReport.failingChecks), missingDark=\(cReport.missingDarkVariants))"
                : notes.joined(separator: "; ")
        }

        let passed = fn.isEmpty && fp.isEmpty && (contrastPassed ?? true)

        return CaseEvalOutcome(
            caseID: manifest.id,
            title: manifest.title,
            split: entry.split,
            kind: manifest.kind,
            relativePath: entry.relativePath,
            expectedRuleIDs: expectedSet.sorted(),
            detectedRuleIDs: detectedSet.sorted(),
            truePositives: tp,
            falsePositives: fp,
            falseNegatives: fn,
            contrastPassed: contrastPassed,
            contrastDetail: contrastDetail,
            passed: passed
        )
    }

    private static func makeRelative(_ absolutePath: String, to rootPath: String) -> String {
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        if absolutePath.hasPrefix(prefix) {
            return String(absolutePath.dropFirst(prefix.count))
        }
        return URL(fileURLWithPath: absolutePath).lastPathComponent
    }
}
