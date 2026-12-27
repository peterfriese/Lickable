import Foundation
import LickableCore
import LickableRules

public enum AppCraftScorer {
    public static func score(
        targetPath: String,
        buildPassed: Bool? = nil,
        engine: RuleEngine = RuleEngine()
    ) async -> AppCraftScore {
        let resolvedPath = URL(fileURLWithPath: targetPath).resolvingSymlinksInPath().standardizedFileURL.path
        let project = ProjectInspector.inspect(path: resolvedPath)
        let scanReport = await engine.scan(
            targetPath: resolvedPath,
            project: project,
            options: ScanOptions(minSeverity: .info, includeTests: false, includePreviews: false, applyIgnores: true)
        )
        let contrastReport = AssetContrastEngine.audit(targetPath: resolvedPath)

        let astFindings = scanReport.findings.filter { $0.category != .assetCatalog }
        let restraintFindings = scanReport.findings.filter { $0.category == .restraint }
        let nonRestraintAST = astFindings.filter { $0.category != .restraint }

        let astErrorCount = nonRestraintAST.filter { $0.severity == .error }.count
        let astWarnCount = nonRestraintAST.filter { $0.severity == .warn }.count
        let astInfoCount = nonRestraintAST.filter { $0.severity == .info }.count

        // Normalize AST density mildly by file count so larger apps aren't unfairly zeroed,
        // while still penalizing every error heavily.
        let fileFactor = max(1.0, sqrt(Double(max(1, scanReport.filesScanned))))
        let weightedPenalty = (Double(astErrorCount) * 14.0 + Double(astWarnCount) * 5.0 + Double(astInfoCount) * 1.5) / fileFactor
        let astScore = max(0.0, 100.0 - weightedPenalty)

        let contrastScore: Double
        if contrastReport.totalChecks == 0 && contrastReport.colorSetsScanned == 0 {
            contrastScore = 100.0
        } else {
            let passRate = contrastReport.totalChecks > 0
                ? Double(contrastReport.passingChecks) / Double(contrastReport.totalChecks)
                : 1.0
            let darkRate = contrastReport.colorSetsScanned > 0
                ? Double(contrastReport.colorSetsScanned - contrastReport.missingDarkVariants) / Double(contrastReport.colorSetsScanned)
                : 1.0
            contrastScore = (passRate * 0.75 + darkRate * 0.25) * 100.0
        }

        let restraintVeto = !restraintFindings.isEmpty
        let restraintScore = max(0.0, 100.0 - Double(restraintFindings.count) * 40.0)

        var overall: Double
        if let built = buildPassed {
            let buildComponent = built ? 100.0 : 0.0
            overall = 0.45 * astScore + 0.20 * contrastScore + 0.15 * restraintScore + 0.20 * buildComponent
            if !built {
                // Non-compiling SwiftUI output is strictly capped
                overall = min(overall, 25.0)
            }
        } else {
            overall = 0.55 * astScore + 0.25 * contrastScore + 0.20 * restraintScore
        }

        // Restraint cap mirrors the Cupertino Craft Floor (<= 60/100 equivalent to <= 3/5)
        if restraintVeto {
            overall = min(overall, 60.0)
        }

        return AppCraftScore(
            target: resolvedPath,
            appName: project.appName,
            minIOSVersion: project.minIOSVersion.description,
            offlinePosture: project.offlinePosture.rawValue,
            filesScanned: scanReport.filesScanned,
            activeLicks: scanReport.activeLicks,
            errorCount: scanReport.errorCount,
            warnCount: scanReport.warnCount,
            infoCount: scanReport.infoCount,
            suppressedCount: scanReport.suppressedCount,
            restraintViolationCount: restraintFindings.count,
            contrastColorSetsScanned: contrastReport.colorSetsScanned,
            contrastChecksTotal: contrastReport.totalChecks,
            contrastChecksPassing: contrastReport.passingChecks,
            missingDarkVariants: contrastReport.missingDarkVariants,
            buildPassed: buildPassed,
            astScore: astScore,
            contrastScore: contrastScore,
            restraintScore: restraintScore,
            overallScore: overall,
            restraintVeto: restraintVeto,
            findings: scanReport.findings
        )
    }

    public static func compare(before: AppCraftScore, after: AppCraftScore) -> CraftScoreDelta {
        let beforeErrors = Set(before.findings.filter { $0.severity == .error }.map { "\($0.ruleID)|\($0.file)|\($0.snippet)" })
        let afterErrors = Set(after.findings.filter { $0.severity == .error }.map { "\($0.ruleID)|\($0.file)|\($0.snippet)" })
        let errorsResolved = beforeErrors.subtracting(afterErrors).count
        let newErrors = afterErrors.subtracting(beforeErrors).count

        let beforeWarns = Set(before.findings.filter { $0.severity == .warn }.map { "\($0.ruleID)|\($0.file)|\($0.snippet)" })
        let afterWarns = Set(after.findings.filter { $0.severity == .warn }.map { "\($0.ruleID)|\($0.file)|\($0.snippet)" })
        let warningsResolved = beforeWarns.subtracting(afterWarns).count
        let newWarnings = afterWarns.subtracting(beforeWarns).count

        let rateBefore = before.contrastChecksTotal > 0
            ? Double(before.contrastChecksPassing) / Double(before.contrastChecksTotal)
            : 1.0
        let rateAfter = after.contrastChecksTotal > 0
            ? Double(after.contrastChecksPassing) / Double(after.contrastChecksTotal)
            : 1.0

        let delta = after.overallScore - before.overallScore
        let restraintDelta = after.restraintViolationCount - before.restraintViolationCount
        let buildOK = after.buildPassed ?? true
        let improved = buildOK && delta > 0.0 && newErrors == 0 && restraintDelta <= 0

        return CraftScoreDelta(
            before: before,
            after: after,
            scoreDelta: delta,
            errorsResolved: errorsResolved,
            newErrors: newErrors,
            warningsResolved: warningsResolved,
            newWarnings: newWarnings,
            restraintViolationsDelta: restraintDelta,
            contrastPassRateBefore: rateBefore,
            contrastPassRateAfter: rateAfter,
            improved: improved
        )
    }
}
