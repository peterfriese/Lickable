import Foundation

public enum Tier1Evaluator {
    public static func run(
        repoRoot: String,
        corpusPath: String? = nil,
        split: EvalSplit = .train,
        maxCleanFPR: Double = 0.0,
        budgets: SkillHygieneBudgets = .default
    ) async -> Tier1EvalReport {
        let rootURL = URL(fileURLWithPath: repoRoot).resolvingSymlinksInPath().standardizedFileURL
        let resolvedCorpus = corpusPath ?? rootURL.appendingPathComponent("evals/corpus").path

        let corpus = await CorpusEvaluator.evaluate(corpusRoot: resolvedCorpus, split: split)
        let hygiene = SkillHygieneEvaluator.evaluate(repoRoot: rootURL.path, budgets: budgets)

        let f1Pts = corpus.macroF1 * 100.0
        let cleanSpecPts = (1.0 - corpus.cleanAppFPR) * 100.0
        let contrastPts = corpus.contrastAccuracy * 100.0
        let hygienePts = hygiene.score

        let composite = 0.45 * f1Pts + 0.30 * cleanSpecPts + 0.15 * contrastPts + 0.10 * hygienePts

        let guardrails: [GuardrailCheck] = [
            GuardrailCheck(
                id: "GR-CLEAN-FPR",
                name: "Clean-App False Positive Ceiling",
                passed: corpus.cleanAppFPR <= maxCleanFPR,
                detail: "cleanAppFPR=\(String(format: "%.4f", corpus.cleanAppFPR)) (max allowed \(String(format: "%.4f", maxCleanFPR)); \(corpus.cleanCasesPassed)/\(corpus.cleanCasesTotal) clean cases passed)"
            ),
            GuardrailCheck(
                id: "GR-SKILL-BUDGET",
                name: "Progressive-Disclosure Line Budget",
                passed: hygiene.skillLineCount <= hygiene.maxSkillLines && hygiene.agentsLineCount <= hygiene.maxAgentsLines,
                detail: "SKILL.md=\(hygiene.skillLineCount)/\(hygiene.maxSkillLines) lines, AGENTS.md=\(hygiene.agentsLineCount)/\(hygiene.maxAgentsLines) lines"
            ),
            GuardrailCheck(
                id: "GR-BROKEN-LINKS",
                name: "Zero Broken Playbook References",
                passed: hygiene.brokenLinks.isEmpty,
                detail: hygiene.brokenLinks.isEmpty ? "All references valid" : "Broken: \(hygiene.brokenLinks.joined(separator: ", "))"
            ),
        ]

        let diagnostics = buildDiagnostics(corpus: corpus, hygiene: hygiene)
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        return Tier1EvalReport(
            timestamp: iso.string(from: Date()),
            repoRoot: rootURL.path,
            split: split,
            compositeScore: composite,
            components: Tier1ScoreComponents(
                ruleMacroF1: f1Pts,
                cleanAppSpecificity: cleanSpecPts,
                contrastAccuracy: contrastPts,
                skillHygiene: hygienePts
            ),
            corpus: corpus,
            hygiene: hygiene,
            guardrails: guardrails,
            allGuardrailsPassed: guardrails.allSatisfy { $0.passed },
            diagnostics: diagnostics
        )
    }

    private static func buildDiagnostics(
        corpus: CorpusEvalReport,
        hygiene: SkillHygieneReport
    ) -> [FailureDiagnostic] {
        var list: [FailureDiagnostic] = []
        var priority = 1

        // 1. Clean-app false positives are highest priority
        for c in corpus.caseOutcomes where c.kind == .astNegative && !c.falsePositives.isEmpty {
            list.append(FailureDiagnostic(
                priority: priority,
                category: "false-positive-clean",
                target: c.caseID,
                summary: "Clean canonical fixture `\(c.caseID)` triggered unexpected rule(s): \(c.falsePositives.joined(separator: ", ")).",
                suggestedFocus: "Tighten AST context scoping in \(c.falsePositives.joined(separator: ", ")) so canonical SwiftUI usage is not flagged."
            ))
            priority += 1
        }

        // 2. Worst-F1 rules across corpus
        let weakRules = corpus.ruleMetrics
            .filter { $0.f1 < 1.0 }
            .sorted { lhs, rhs in
                if lhs.fp != rhs.fp { return lhs.fp > rhs.fp }
                if lhs.f1 != rhs.f1 { return lhs.f1 < rhs.f1 }
                return lhs.ruleID < rhs.ruleID
            }

        for r in weakRules.prefix(10) {
            list.append(FailureDiagnostic(
                priority: priority,
                category: r.fp > 0 ? "rule-false-positive" : "rule-false-negative",
                target: r.ruleID,
                summary: "Rule `\(r.ruleID)` has F1=\(String(format: "%.2f", r.f1)) (TP=\(r.tp), FP=\(r.fp), FN=\(r.fn)).",
                suggestedFocus: r.fp > 0
                    ? "Inspect AST rule `\(r.ruleID)` for over-broad matching."
                    : "Inspect AST rule `\(r.ruleID)` for missed syntax patterns in train fixtures."
            ))
            priority += 1
        }

        // 3. Contrast expectation failures
        for c in corpus.caseOutcomes where c.contrastPassed == false {
            list.append(FailureDiagnostic(
                priority: priority,
                category: "contrast-accuracy",
                target: c.caseID,
                summary: "Contrast case `\(c.caseID)` mismatch: \(c.contrastDetail ?? "failed").",
                suggestedFocus: "Check AssetContrastEngine parsing/thresholds for \(c.relativePath)."
            ))
            priority += 1
        }

        // 4. Skill hygiene issues
        for issue in hygiene.issues {
            list.append(FailureDiagnostic(
                priority: priority,
                category: "skill-hygiene",
                target: issue.file,
                summary: "[\(issue.code)] \(issue.message)",
                suggestedFocus: "Fix \(issue.file) to satisfy progressive disclosure and link integrity."
            ))
            priority += 1
        }

        return list
    }
}

public enum EvalRenderer {
    public static func renderMarkdown(_ report: Tier1EvalReport) -> String {
        var lines: [String] = []
        lines.append("# Lickable Tier 1 Evaluation Report")
        lines.append("")
        lines.append("- **Split:** `\(report.split.rawValue)`")
        lines.append("- **Composite Tier 1 Score:** **\(String(format: "%.2f", report.compositeScore)) / 100**")
        lines.append("- **Guardrails:** \(report.allGuardrailsPassed ? "PASS" : "**FAIL**")")
        lines.append("")
        lines.append("## Score Breakdown")
        lines.append("| Component | Weight | Score |")
        lines.append("| :--- | :---: | :---: |")
        lines.append("| AST Rule Macro-F1 | 45% | \(String(format: "%.2f", report.components.ruleMacroF1)) |")
        lines.append("| Clean-App Specificity (1 - FPR) | 30% | \(String(format: "%.2f", report.components.cleanAppSpecificity)) |")
        lines.append("| Asset Contrast Accuracy | 15% | \(String(format: "%.2f", report.components.contrastAccuracy)) |")
        lines.append("| Skill & Prompt Hygiene | 10% | \(String(format: "%.2f", report.components.skillHygiene)) |")
        lines.append("")
        lines.append("## Guardrails")
        for g in report.guardrails {
            lines.append("- [\(g.passed ? "x" : " ")] **\(g.name)** (`\(g.id)`): \(g.detail)")
        }
        lines.append("")
        lines.append("## Corpus Summary")
        lines.append("- Cases: `\(report.corpus.passedCases)/\(report.corpus.totalCases)` passed (`\(report.corpus.positiveCases)` positive, `\(report.corpus.negativeCases)` negative, `\(report.corpus.contrastCases)` contrast)")
        lines.append("- Macro P / R / F1: `\(String(format: "%.3f", report.corpus.macroPrecision))` / `\(String(format: "%.3f", report.corpus.macroRecall))` / `\(String(format: "%.3f", report.corpus.macroF1))`")
        lines.append("- Clean-App FPR: `\(String(format: "%.4f", report.corpus.cleanAppFPR))` (`\(report.corpus.cleanCasesPassed)/\(report.corpus.cleanCasesTotal)` clean)")
        lines.append("- Rules Exercised: `\(report.corpus.rulesCovered)/\(report.corpus.totalRegisteredRules)`")

        if !report.diagnostics.isEmpty {
            lines.append("")
            lines.append("## Top Failure Diagnostics")
            for d in report.diagnostics.prefix(15) {
                lines.append("\(d.priority). **[\(d.category)]** `\(d.target)` — \(d.summary) _Focus: \(d.suggestedFocus)_")
            }
        }
        return lines.joined(separator: "\n")
    }

    public static func renderMarkdown(_ report: CorpusEvalReport) -> String {
        var lines: [String] = []
        lines.append("# Lickable Corpus Evaluation (`\(report.split.rawValue)`)")
        lines.append("")
        lines.append("- **Cases Passed:** `\(report.passedCases)/\(report.totalCases)`")
        lines.append("- **Macro Precision / Recall / F1:** `\(String(format: "%.3f", report.macroPrecision))` / `\(String(format: "%.3f", report.macroRecall))` / `\(String(format: "%.3f", report.macroF1))`")
        lines.append("- **Micro Precision / Recall / F1:** `\(String(format: "%.3f", report.microPrecision))` / `\(String(format: "%.3f", report.microRecall))` / `\(String(format: "%.3f", report.microF1))`")
        lines.append("- **Clean-App FPR:** `\(String(format: "%.4f", report.cleanAppFPR))` (`\(report.cleanCasesPassed)/\(report.cleanCasesTotal)`)")
        lines.append("- **Contrast Accuracy:** `\(String(format: "%.2f%%", report.contrastAccuracy * 100))`")
        lines.append("")

        let failed = report.caseOutcomes.filter { !$0.passed }
        if failed.isEmpty {
            lines.append("All corpus cases passed.")
        } else {
            lines.append("## Failing Cases")
            lines.append("| Case | Kind | False Positives | False Negatives | Contrast |")
            lines.append("| :--- | :--- | :--- | :--- | :--- |")
            for c in failed {
                let fp = c.falsePositives.isEmpty ? "—" : c.falsePositives.joined(separator: ", ")
                let fn = c.falseNegatives.isEmpty ? "—" : c.falseNegatives.joined(separator: ", ")
                let ct = c.contrastDetail ?? "—"
                lines.append("| `\(c.caseID)` | `\(c.kind.rawValue)` | \(fp) | \(fn) | \(ct) |")
            }
        }
        return lines.joined(separator: "\n")
    }

    public static func renderMarkdown(_ score: AppCraftScore) -> String {
        var lines: [String] = []
        lines.append("# Lickable App Craft Score — \(score.appName)")
        lines.append("")
        lines.append("- **Overall Score:** **\(String(format: "%.2f", score.overallScore)) / 100**\(score.restraintVeto ? " _(Capped by Restraint Veto)_" : "")")
        lines.append("- **AST Score:** \(String(format: "%.2f", score.astScore)) (`\(score.errorCount)` error, `\(score.warnCount)` warn, `\(score.infoCount)` info)")
        lines.append("- **Contrast Score:** \(String(format: "%.2f", score.contrastScore)) (`\(score.contrastChecksPassing)/\(score.contrastChecksTotal)` checks passing, `\(score.missingDarkVariants)` missing dark)")
        lines.append("- **Restraint Score:** \(String(format: "%.2f", score.restraintScore)) (`\(score.restraintViolationCount)` violations)")
        if let built = score.buildPassed {
            lines.append("- **Build Status:** \(built ? "PASS" : "**FAIL**")")
        }
        return lines.joined(separator: "\n")
    }

    public static func renderMarkdown(_ delta: CraftScoreDelta) -> String {
        var lines: [String] = []
        lines.append("# Lickable App Craft Delta — \(delta.after.appName)")
        lines.append("")
        let sign = delta.scoreDelta >= 0 ? "+" : ""
        lines.append("- **Score:** `\(String(format: "%.2f", delta.before.overallScore))` -> **\(String(format: "%.2f", delta.after.overallScore))** (`\(sign)\(String(format: "%.2f", delta.scoreDelta))`)")
        lines.append("- **Improved:** \(delta.improved ? "YES" : "NO")")
        lines.append("- **Errors Resolved / New:** `\(delta.errorsResolved)` / `\(delta.newErrors)`")
        lines.append("- **Warnings Resolved / New:** `\(delta.warningsResolved)` / `\(delta.newWarnings)`")
        lines.append("- **Restraint Violations Delta:** `\(delta.restraintViolationsDelta)`")
        return lines.joined(separator: "\n")
    }

    public static func renderMarkdown(_ report: SkillHygieneReport) -> String {
        var lines: [String] = []
        lines.append("# Lickable Skill Hygiene Report")
        lines.append("")
        lines.append("- **Score:** **\(String(format: "%.2f", report.score)) / 100**")
        lines.append("- **SKILL.md Lines:** `\(report.skillLineCount) / \(report.maxSkillLines)`")
        lines.append("- **AGENTS.md Lines:** `\(report.agentsLineCount) / \(report.maxAgentsLines)`")
        lines.append("- **Playbooks Routed:** `\(report.playbooksRouted) / \(report.playbooksOnDisk)`")
        lines.append("- **Broken Links:** `\(report.brokenLinks.count)`")
        if !report.issues.isEmpty {
            lines.append("")
            lines.append("## Issues")
            for issue in report.issues {
                lines.append("- **[\(issue.severity.uppercased()) `\(issue.code)`]** `\(issue.file)`: \(issue.message)")
            }
        }
        return lines.joined(separator: "\n")
    }
}
