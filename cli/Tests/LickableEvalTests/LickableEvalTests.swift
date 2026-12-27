import Foundation
import Testing
@testable import LickableCore
@testable import LickableEval
@testable import LickableRules

@Suite("LickableEval Engine Tests")
struct LickableEvalTests {
    private func makeTempDir(_ prefix: String) throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-eval-\(prefix)-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @Test("CorpusEvaluator computes TP, FP, FN, Macro-F1, and Clean-App FPR accurately")
    func corpusPrecisionRecallAndCleanFPR() async throws {
        let root = try makeTempDir("corpus")
        defer { try? FileManager.default.removeItem(at: root) }

        // 1. Positive train case (hits LK-S01 & LK-S04)
        let posDir = root.appendingPathComponent("train/ast-cases/pos-surface")
        try FileManager.default.createDirectory(at: posDir, withIntermediateDirectories: true)
        try """
        {
          "id": "pos-surface",
          "title": "Hidden list ground and fixed font",
          "kind": "ast-positive",
          "minIOSVersion": "26.0",
          "expectedRuleIDs": ["LK-S01", "LK-S04"],
          "exactMatch": true
        }
        """.write(to: posDir.appendingPathComponent("case.json"), atomically: true, encoding: .utf8)
        try """
        import SwiftUI
        struct BadListView: View {
            var body: some View {
                List {
                    Text("Row").font(.system(size: 14))
                }
                .scrollContentBackground(.hidden)
            }
        }
        """.write(to: posDir.appendingPathComponent("BadListView.swift"), atomically: true, encoding: .utf8)

        // 2. Clean canonical negative train case (must produce 0 findings)
        let negDir = root.appendingPathComponent("train/ast-cases/neg-canonical")
        try FileManager.default.createDirectory(at: negDir, withIntermediateDirectories: true)
        try """
        {
          "id": "neg-canonical",
          "title": "Clean Apple Notes style list",
          "kind": "ast-negative",
          "minIOSVersion": "26.0",
          "offlinePosture": "offline-first",
          "expectedRuleIDs": []
        }
        """.write(to: negDir.appendingPathComponent("case.json"), atomically: true, encoding: .utf8)
        try """
        import SwiftUI
        struct GoodItem: Identifiable { let id: UUID; let name: String }
        struct GoodListView: View {
            let items: [GoodItem]
            var body: some View {
                List(items) { item in
                    Label(item.name, systemImage: "checkmark.circle.fill")
                        .font(.body)
                }
                .listStyle(.insetGrouped)
            }
        }
        """.write(to: negDir.appendingPathComponent("GoodListView.swift"), atomically: true, encoding: .utf8)

        // 3. Holdout case (must be isolated when evaluating split == .train)
        let holdoutDir = root.appendingPathComponent("holdout/ast-cases/holdout-one")
        try FileManager.default.createDirectory(at: holdoutDir, withIntermediateDirectories: true)
        try """
        {
          "id": "holdout-one",
          "title": "Holdout legacy navigation view",
          "kind": "ast-positive",
          "expectedRuleIDs": ["LK-P05"]
        }
        """.write(to: holdoutDir.appendingPathComponent("case.json"), atomically: true, encoding: .utf8)
        try """
        import SwiftUI
        struct OldNav: View {
            var body: some View {
                NavigationView { Text("Hi") }
            }
        }
        """.write(to: holdoutDir.appendingPathComponent("OldNav.swift"), atomically: true, encoding: .utf8)

        let trainReport = await CorpusEvaluator.evaluate(corpusRoot: root.path, split: .train)
        #expect(trainReport.totalCases == 2)
        #expect(trainReport.passedCases == 2)
        #expect(trainReport.cleanCasesTotal == 1)
        #expect(trainReport.cleanCasesPassed == 1)
        #expect(trainReport.cleanAppFPR == 0.0)
        #expect(trainReport.macroF1 == 1.0)

        let holdoutReport = await CorpusEvaluator.evaluate(corpusRoot: root.path, split: .holdout)
        #expect(holdoutReport.totalCases == 1)
        #expect(holdoutReport.passedCases == 1)
        #expect(holdoutReport.caseOutcomes.first?.caseID == "holdout-one")
    }

    @Test("AppCraftScorer caps score on Restraint veto and tracks positive before/after delta")
    func appCraftScorerAndDelta() async throws {
        let beforeDir = try makeTempDir("app-before")
        let afterDir = try makeTempDir("app-after")
        defer {
            try? FileManager.default.removeItem(at: beforeDir)
            try? FileManager.default.removeItem(at: afterDir)
        }

        let productMD = """
        ---
        app_name: SampleNotes
        min_ios_version: "26.0"
        offline_posture: offline-first
        ---
        # SampleNotes
        """
        try productMD.write(to: beforeDir.appendingPathComponent("PRODUCT.md"), atomically: true, encoding: .utf8)
        try productMD.write(to: afterDir.appendingPathComponent("PRODUCT.md"), atomically: true, encoding: .utf8)

        try """
        import SwiftUI
        struct FlawedView: View {
            var body: some View {
                List {
                    Text("Note").font(.system(size: 13))
                    Text("Tip: Swipe to delete — Got it")
                }
                .scrollContentBackground(.hidden)
                .toolbar {
                    ToolbarItem { Text("Offline") }
                }
            }
        }
        """.write(to: beforeDir.appendingPathComponent("FlawedView.swift"), atomically: true, encoding: .utf8)

        try """
        import SwiftUI
        struct CleanView: View {
            var body: some View {
                List {
                    Text("Note").font(.body)
                }
                .listStyle(.insetGrouped)
            }
        }
        """.write(to: afterDir.appendingPathComponent("FlawedView.swift"), atomically: true, encoding: .utf8)

        let before = await AppCraftScorer.score(targetPath: beforeDir.path, buildPassed: true)
        let after = await AppCraftScorer.score(targetPath: afterDir.path, buildPassed: true)
        let delta = AppCraftScorer.compare(before: before, after: after)

        #expect(before.restraintVeto == true)
        #expect(before.overallScore <= 60.0)
        #expect(after.restraintVeto == false)
        #expect(after.overallScore == 100.0)
        #expect(delta.improved == true)
        #expect(delta.scoreDelta > 30.0)
        #expect(delta.newErrors == 0)
        #expect(delta.restraintViolationsDelta < 0)
    }

    @Test("SkillHygieneEvaluator enforces line budgets and catches broken playbook links")
    func skillHygieneChecks() throws {
        let root = try makeTempDir("hygiene")
        defer { try? FileManager.default.removeItem(at: root) }

        let refsDir = root.appendingPathComponent("skills/lickable/references")
        let rulesDir = root.appendingPathComponent("rules")
        try FileManager.default.createDirectory(at: refsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: rulesDir, withIntermediateDirectories: true)

        try """
        ---
        name: lickable
        description: Test skill
        ---
        # Lickable
        See `references/audit.md` and `references/missing.md`.
        """.write(to: root.appendingPathComponent("skills/lickable/SKILL.md"), atomically: true, encoding: .utf8)
        try "# Rules\nStay native.\n".write(to: rulesDir.appendingPathComponent("AGENTS.md"), atomically: true, encoding: .utf8)
        try "# Audit\n".write(to: refsDir.appendingPathComponent("audit.md"), atomically: true, encoding: .utf8)
        try "# Orphan\n".write(to: refsDir.appendingPathComponent("orphan.md"), atomically: true, encoding: .utf8)

        let report = SkillHygieneEvaluator.evaluate(repoRoot: root.path)
        #expect(report.passedGuardrails == false)
        #expect(report.brokenLinks.contains("SKILL.md -> references/missing.md"))
        #expect(report.unroutedPlaybooks.contains("references/orphan.md"))
        #expect(report.score < 100.0)
    }
}
