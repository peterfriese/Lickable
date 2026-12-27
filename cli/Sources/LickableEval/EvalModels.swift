import Foundation
import LickableCore
import LickableRules

public enum EvalSplit: String, Sendable, Equatable, Codable, CaseIterable {
    case train
    case holdout
    case all
}

public enum EvalCaseKind: String, Sendable, Equatable, Codable, CaseIterable {
    case astPositive = "ast-positive"
    case astNegative = "ast-negative"
    case contrast = "contrast"
    case app = "app"
}

public struct EvalCaseManifest: Sendable, Equatable, Codable {
    public let id: String
    public let title: String
    public let kind: EvalCaseKind
    public let description: String?
    public let minIOSVersion: String?
    public let offlinePosture: String?
    public let platforms: [String]?
    public let targetsIPad: Bool?
    public let targetsIPhoneDuo: Bool?
    public let includePreviews: Bool?
    public let expectedRuleIDs: [String]
    public let forbiddenRuleIDs: [String]
    public let exactMatch: Bool?
    public let expectedContrastFailures: Int?
    public let expectedMissingDarkVariants: Int?

    public init(
        id: String,
        title: String,
        kind: EvalCaseKind,
        description: String? = nil,
        minIOSVersion: String? = nil,
        offlinePosture: String? = nil,
        platforms: [String]? = nil,
        targetsIPad: Bool? = nil,
        targetsIPhoneDuo: Bool? = nil,
        includePreviews: Bool? = nil,
        expectedRuleIDs: [String] = [],
        forbiddenRuleIDs: [String] = [],
        exactMatch: Bool? = nil,
        expectedContrastFailures: Int? = nil,
        expectedMissingDarkVariants: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.description = description
        self.minIOSVersion = minIOSVersion
        self.offlinePosture = offlinePosture
        self.platforms = platforms
        self.targetsIPad = targetsIPad
        self.targetsIPhoneDuo = targetsIPhoneDuo
        self.includePreviews = includePreviews
        self.expectedRuleIDs = expectedRuleIDs
        self.forbiddenRuleIDs = forbiddenRuleIDs
        self.exactMatch = exactMatch
        self.expectedContrastFailures = expectedContrastFailures
        self.expectedMissingDarkVariants = expectedMissingDarkVariants
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.title = try c.decode(String.self, forKey: .title)
        self.kind = try c.decode(EvalCaseKind.self, forKey: .kind)
        self.description = try c.decodeIfPresent(String.self, forKey: .description)
        self.minIOSVersion = try c.decodeIfPresent(String.self, forKey: .minIOSVersion)
        self.offlinePosture = try c.decodeIfPresent(String.self, forKey: .offlinePosture)
        self.platforms = try c.decodeIfPresent([String].self, forKey: .platforms)
        self.targetsIPad = try c.decodeIfPresent(Bool.self, forKey: .targetsIPad)
        self.targetsIPhoneDuo = try c.decodeIfPresent(Bool.self, forKey: .targetsIPhoneDuo)
        self.includePreviews = try c.decodeIfPresent(Bool.self, forKey: .includePreviews)
        self.expectedRuleIDs = try c.decodeIfPresent([String].self, forKey: .expectedRuleIDs) ?? []
        self.forbiddenRuleIDs = try c.decodeIfPresent([String].self, forKey: .forbiddenRuleIDs) ?? []
        self.exactMatch = try c.decodeIfPresent(Bool.self, forKey: .exactMatch)
        self.expectedContrastFailures = try c.decodeIfPresent(Int.self, forKey: .expectedContrastFailures)
        self.expectedMissingDarkVariants = try c.decodeIfPresent(Int.self, forKey: .expectedMissingDarkVariants)
    }
}

public struct CaseEvalOutcome: Sendable, Equatable, Codable {
    public let caseID: String
    public let title: String
    public let split: String
    public let kind: EvalCaseKind
    public let relativePath: String
    public let expectedRuleIDs: [String]
    public let detectedRuleIDs: [String]
    public let truePositives: [String]
    public let falsePositives: [String]
    public let falseNegatives: [String]
    public let contrastPassed: Bool?
    public let contrastDetail: String?
    public let passed: Bool

    public init(
        caseID: String,
        title: String,
        split: String,
        kind: EvalCaseKind,
        relativePath: String,
        expectedRuleIDs: [String],
        detectedRuleIDs: [String],
        truePositives: [String],
        falsePositives: [String],
        falseNegatives: [String],
        contrastPassed: Bool? = nil,
        contrastDetail: String? = nil,
        passed: Bool
    ) {
        self.caseID = caseID
        self.title = title
        self.split = split
        self.kind = kind
        self.relativePath = relativePath
        self.expectedRuleIDs = expectedRuleIDs
        self.detectedRuleIDs = detectedRuleIDs
        self.truePositives = truePositives
        self.falsePositives = falsePositives
        self.falseNegatives = falseNegatives
        self.contrastPassed = contrastPassed
        self.contrastDetail = contrastDetail
        self.passed = passed
    }
}

public struct RuleConfusionMetrics: Sendable, Equatable, Codable {
    public let ruleID: String
    public let tp: Int
    public let fp: Int
    public let fn: Int
    public let precision: Double
    public let recall: Double
    public let f1: Double

    public init(ruleID: String, tp: Int, fp: Int, fn: Int) {
        self.ruleID = ruleID
        self.tp = tp
        self.fp = fp
        self.fn = fn
        let p = (tp + fp) > 0 ? Double(tp) / Double(tp + fp) : 1.0
        let r = (tp + fn) > 0 ? Double(tp) / Double(tp + fn) : 1.0
        let f = (p + r) > 0 ? (2.0 * p * r) / (p + r) : 0.0
        self.precision = round4(p)
        self.recall = round4(r)
        self.f1 = round4(f)
    }
}

public struct CorpusEvalReport: Sendable, Equatable, Codable {
    public let corpusRoot: String
    public let split: EvalSplit
    public let totalCases: Int
    public let passedCases: Int
    public let positiveCases: Int
    public let negativeCases: Int
    public let contrastCases: Int
    public let cleanCasesTotal: Int
    public let cleanCasesPassed: Int
    public let cleanAppFPR: Double
    public let macroPrecision: Double
    public let macroRecall: Double
    public let macroF1: Double
    public let microPrecision: Double
    public let microRecall: Double
    public let microF1: Double
    public let contrastAccuracy: Double
    public let rulesCovered: Int
    public let totalRegisteredRules: Int
    public let ruleMetrics: [RuleConfusionMetrics]
    public let caseOutcomes: [CaseEvalOutcome]

    public init(
        corpusRoot: String,
        split: EvalSplit,
        totalCases: Int,
        passedCases: Int,
        positiveCases: Int,
        negativeCases: Int,
        contrastCases: Int,
        cleanCasesTotal: Int,
        cleanCasesPassed: Int,
        cleanAppFPR: Double,
        macroPrecision: Double,
        macroRecall: Double,
        macroF1: Double,
        microPrecision: Double,
        microRecall: Double,
        microF1: Double,
        contrastAccuracy: Double,
        rulesCovered: Int,
        totalRegisteredRules: Int,
        ruleMetrics: [RuleConfusionMetrics],
        caseOutcomes: [CaseEvalOutcome]
    ) {
        self.corpusRoot = corpusRoot
        self.split = split
        self.totalCases = totalCases
        self.passedCases = passedCases
        self.positiveCases = positiveCases
        self.negativeCases = negativeCases
        self.contrastCases = contrastCases
        self.cleanCasesTotal = cleanCasesTotal
        self.cleanCasesPassed = cleanCasesPassed
        self.cleanAppFPR = round4(cleanAppFPR)
        self.macroPrecision = round4(macroPrecision)
        self.macroRecall = round4(macroRecall)
        self.macroF1 = round4(macroF1)
        self.microPrecision = round4(microPrecision)
        self.microRecall = round4(microRecall)
        self.microF1 = round4(microF1)
        self.contrastAccuracy = round4(contrastAccuracy)
        self.rulesCovered = rulesCovered
        self.totalRegisteredRules = totalRegisteredRules
        self.ruleMetrics = ruleMetrics
        self.caseOutcomes = caseOutcomes
    }
}

public struct AppCraftScore: Sendable, Equatable, Codable {
    public let target: String
    public let appName: String
    public let minIOSVersion: String
    public let offlinePosture: String
    public let filesScanned: Int
    public let activeLicks: [String]
    public let errorCount: Int
    public let warnCount: Int
    public let infoCount: Int
    public let suppressedCount: Int
    public let restraintViolationCount: Int
    public let contrastColorSetsScanned: Int
    public let contrastChecksTotal: Int
    public let contrastChecksPassing: Int
    public let missingDarkVariants: Int
    public let buildPassed: Bool?
    public let astScore: Double
    public let contrastScore: Double
    public let restraintScore: Double
    public let overallScore: Double
    public let restraintVeto: Bool
    public let findings: [Finding]

    public init(
        target: String,
        appName: String,
        minIOSVersion: String,
        offlinePosture: String,
        filesScanned: Int,
        activeLicks: [String],
        errorCount: Int,
        warnCount: Int,
        infoCount: Int,
        suppressedCount: Int,
        restraintViolationCount: Int,
        contrastColorSetsScanned: Int,
        contrastChecksTotal: Int,
        contrastChecksPassing: Int,
        missingDarkVariants: Int,
        buildPassed: Bool?,
        astScore: Double,
        contrastScore: Double,
        restraintScore: Double,
        overallScore: Double,
        restraintVeto: Bool,
        findings: [Finding]
    ) {
        self.target = target
        self.appName = appName
        self.minIOSVersion = minIOSVersion
        self.offlinePosture = offlinePosture
        self.filesScanned = filesScanned
        self.activeLicks = activeLicks
        self.errorCount = errorCount
        self.warnCount = warnCount
        self.infoCount = infoCount
        self.suppressedCount = suppressedCount
        self.restraintViolationCount = restraintViolationCount
        self.contrastColorSetsScanned = contrastColorSetsScanned
        self.contrastChecksTotal = contrastChecksTotal
        self.contrastChecksPassing = contrastChecksPassing
        self.missingDarkVariants = missingDarkVariants
        self.buildPassed = buildPassed
        self.astScore = round2(astScore)
        self.contrastScore = round2(contrastScore)
        self.restraintScore = round2(restraintScore)
        self.overallScore = round2(overallScore)
        self.restraintVeto = restraintVeto
        self.findings = findings
    }
}

public struct CraftScoreDelta: Sendable, Equatable, Codable {
    public let before: AppCraftScore
    public let after: AppCraftScore
    public let scoreDelta: Double
    public let errorsResolved: Int
    public let newErrors: Int
    public let warningsResolved: Int
    public let newWarnings: Int
    public let restraintViolationsDelta: Int
    public let contrastPassRateBefore: Double
    public let contrastPassRateAfter: Double
    public let improved: Bool

    public init(
        before: AppCraftScore,
        after: AppCraftScore,
        scoreDelta: Double,
        errorsResolved: Int,
        newErrors: Int,
        warningsResolved: Int,
        newWarnings: Int,
        restraintViolationsDelta: Int,
        contrastPassRateBefore: Double,
        contrastPassRateAfter: Double,
        improved: Bool
    ) {
        self.before = before
        self.after = after
        self.scoreDelta = round2(scoreDelta)
        self.errorsResolved = errorsResolved
        self.newErrors = newErrors
        self.warningsResolved = warningsResolved
        self.newWarnings = newWarnings
        self.restraintViolationsDelta = restraintViolationsDelta
        self.contrastPassRateBefore = round4(contrastPassRateBefore)
        self.contrastPassRateAfter = round4(contrastPassRateAfter)
        self.improved = improved
    }
}

public struct SkillHygieneIssue: Sendable, Equatable, Codable {
    public let severity: String
    public let file: String
    public let code: String
    public let message: String

    public init(severity: String, file: String, code: String, message: String) {
        self.severity = severity
        self.file = file
        self.code = code
        self.message = message
    }
}

public struct SkillHygieneReport: Sendable, Equatable, Codable {
    public let repoRoot: String
    public let score: Double
    public let skillLineCount: Int
    public let maxSkillLines: Int
    public let agentsLineCount: Int
    public let maxAgentsLines: Int
    public let playbooksOnDisk: Int
    public let playbooksRouted: Int
    public let unroutedPlaybooks: [String]
    public let brokenLinks: [String]
    public let issues: [SkillHygieneIssue]
    public let passedGuardrails: Bool

    public init(
        repoRoot: String,
        score: Double,
        skillLineCount: Int,
        maxSkillLines: Int,
        agentsLineCount: Int,
        maxAgentsLines: Int,
        playbooksOnDisk: Int,
        playbooksRouted: Int,
        unroutedPlaybooks: [String],
        brokenLinks: [String],
        issues: [SkillHygieneIssue],
        passedGuardrails: Bool
    ) {
        self.repoRoot = repoRoot
        self.score = round2(score)
        self.skillLineCount = skillLineCount
        self.maxSkillLines = maxSkillLines
        self.agentsLineCount = agentsLineCount
        self.maxAgentsLines = maxAgentsLines
        self.playbooksOnDisk = playbooksOnDisk
        self.playbooksRouted = playbooksRouted
        self.unroutedPlaybooks = unroutedPlaybooks
        self.brokenLinks = brokenLinks
        self.issues = issues
        self.passedGuardrails = passedGuardrails
    }
}

public struct GuardrailCheck: Sendable, Equatable, Codable {
    public let id: String
    public let name: String
    public let passed: Bool
    public let detail: String

    public init(id: String, name: String, passed: Bool, detail: String) {
        self.id = id
        self.name = name
        self.passed = passed
        self.detail = detail
    }
}

public struct FailureDiagnostic: Sendable, Equatable, Codable {
    public let priority: Int
    public let category: String
    public let target: String
    public let summary: String
    public let suggestedFocus: String

    public init(priority: Int, category: String, target: String, summary: String, suggestedFocus: String) {
        self.priority = priority
        self.category = category
        self.target = target
        self.summary = summary
        self.suggestedFocus = suggestedFocus
    }
}

public struct Tier1ScoreComponents: Sendable, Equatable, Codable {
    public let ruleMacroF1: Double
    public let cleanAppSpecificity: Double
    public let contrastAccuracy: Double
    public let skillHygiene: Double

    public init(
        ruleMacroF1: Double,
        cleanAppSpecificity: Double,
        contrastAccuracy: Double,
        skillHygiene: Double
    ) {
        self.ruleMacroF1 = round2(ruleMacroF1)
        self.cleanAppSpecificity = round2(cleanAppSpecificity)
        self.contrastAccuracy = round2(contrastAccuracy)
        self.skillHygiene = round2(skillHygiene)
    }
}

public struct Tier1EvalReport: Sendable, Equatable, Codable {
    public let schemaVersion: Int
    public let timestamp: String
    public let repoRoot: String
    public let split: EvalSplit
    public let compositeScore: Double
    public let components: Tier1ScoreComponents
    public let corpus: CorpusEvalReport
    public let hygiene: SkillHygieneReport
    public let guardrails: [GuardrailCheck]
    public let allGuardrailsPassed: Bool
    public let diagnostics: [FailureDiagnostic]

    public init(
        schemaVersion: Int = 1,
        timestamp: String,
        repoRoot: String,
        split: EvalSplit,
        compositeScore: Double,
        components: Tier1ScoreComponents,
        corpus: CorpusEvalReport,
        hygiene: SkillHygieneReport,
        guardrails: [GuardrailCheck],
        allGuardrailsPassed: Bool,
        diagnostics: [FailureDiagnostic]
    ) {
        self.schemaVersion = schemaVersion
        self.timestamp = timestamp
        self.repoRoot = repoRoot
        self.split = split
        self.compositeScore = round2(compositeScore)
        self.components = components
        self.corpus = corpus
        self.hygiene = hygiene
        self.guardrails = guardrails
        self.allGuardrailsPassed = allGuardrailsPassed
        self.diagnostics = diagnostics
    }
}

@inline(__always)
func round2(_ value: Double) -> Double {
    (value * 100.0).rounded() / 100.0
}

@inline(__always)
func round4(_ value: Double) -> Double {
    (value * 10000.0).rounded() / 10000.0
}
