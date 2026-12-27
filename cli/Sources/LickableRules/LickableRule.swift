import Foundation
import LickableCore
import SwiftSyntax

public enum RuleSeverity: String, Sendable, Equatable, Hashable, Comparable, Codable, CaseIterable {
    case info
    case warn
    case error

    private var rank: Int {
        switch self {
        case .info: return 1
        case .warn: return 2
        case .error: return 3
        }
    }

    public static func < (lhs: RuleSeverity, rhs: RuleSeverity) -> Bool {
        lhs.rank < rhs.rank
    }
}

public enum RuleCategory: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
    case surfaces
    case controls
    case sheetsAndKeyboard
    case liquidGlass
    case adaptivity
    case typography
    case accessibility
    case identityAndPerf
    case restraint
    case assetCatalog
}

public struct AppleDocRef: Sendable, Equatable, Codable {
    public let higTopic: String?
    public let xcodeDoc: String?
    public let skill: String?

    public init(higTopic: String? = nil, xcodeDoc: String? = nil, skill: String? = nil) {
        self.higTopic = higTopic
        self.xcodeDoc = xcodeDoc
        self.skill = skill
    }
}

public struct RuleApplicability: Sendable, Equatable {
    public let minIOSVersion: SemanticVersion?
    public let requiresOfflineFirst: Bool
    public let requiresIPhoneDuo: Bool
    public let requiredPlatform: PlatformTarget?

    public static let always = RuleApplicability()

    public init(
        minIOSVersion: SemanticVersion? = nil,
        requiresOfflineFirst: Bool = false,
        requiresIPhoneDuo: Bool = false,
        requiredPlatform: PlatformTarget? = nil
    ) {
        self.minIOSVersion = minIOSVersion
        self.requiresOfflineFirst = requiresOfflineFirst
        self.requiresIPhoneDuo = requiresIPhoneDuo
        self.requiredPlatform = requiredPlatform
    }

    public func isApplicable(to project: ProjectContext) -> Bool {
        if let minVer = minIOSVersion, project.minIOSVersion < minVer {
            return false
        }
        if requiresOfflineFirst && project.offlinePosture != .offlineFirst {
            return false
        }
        if requiresIPhoneDuo && !project.targetsIPhoneDuo {
            return false
        }
        if let platform = requiredPlatform, !project.platforms.contains(platform) {
            return false
        }
        return true
    }
}

public struct Finding: Sendable, Equatable, Codable {
    public let ruleID: String
    public let lickID: String
    public let category: RuleCategory
    public var severity: RuleSeverity
    public let file: String
    public let line: Int
    public let column: Int
    public let title: String
    public let message: String
    public let snippet: String
    public let fix: String
    public let appleDocRef: AppleDocRef?

    public init(
        ruleID: String,
        lickID: String,
        category: RuleCategory,
        severity: RuleSeverity,
        file: String,
        line: Int,
        column: Int,
        title: String,
        message: String,
        snippet: String,
        fix: String,
        appleDocRef: AppleDocRef? = nil
    ) {
        self.ruleID = ruleID
        self.lickID = lickID
        self.category = category
        self.severity = severity
        self.file = file
        self.line = line
        self.column = column
        self.title = title
        self.message = message
        self.snippet = snippet
        self.fix = fix
        self.appleDocRef = appleDocRef
    }
}

public struct FileContext: @unchecked Sendable {
    public let tree: SourceFileSyntax
    public let sourceText: String
    public let lines: [String]
    public let relativePath: String
    public let converter: SourceLocationConverter
    public let project: ProjectContext
    public let previewLineRanges: [ClosedRange<Int>]
    public let includePreviews: Bool
    public let inlineIgnores: [Int: Set<String>]

    public init(
        tree: SourceFileSyntax,
        sourceText: String,
        relativePath: String,
        project: ProjectContext,
        includePreviews: Bool = false
    ) {
        self.tree = tree
        self.sourceText = sourceText
        self.lines = sourceText.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        self.relativePath = relativePath
        let conv = SourceLocationConverter(fileName: relativePath, tree: tree)
        self.converter = conv
        self.project = project
        self.previewLineRanges = SyntaxHelpers.previewLineRanges(in: tree, converter: conv)
        self.includePreviews = includePreviews
        self.inlineIgnores = Self.parseInlineIgnores(lines: self.lines)
    }

    public func location(of node: some SyntaxProtocol) -> (line: Int, column: Int) {
        let anchorPosition: AbsolutePosition
        if let call = node.as(FunctionCallExprSyntax.self),
           let member = call.calledExpression.as(MemberAccessExprSyntax.self),
           member.base != nil {
            anchorPosition = member.period.positionAfterSkippingLeadingTrivia
        } else {
            anchorPosition = node.positionAfterSkippingLeadingTrivia
        }
        let loc = converter.location(for: anchorPosition)
        return (loc.line, loc.column)
    }

    public func isInPreview(line: Int) -> Bool {
        guard !includePreviews else { return false }
        return previewLineRanges.contains { $0.contains(line) }
    }

    public func isInlineIgnored(ruleID: String, line: Int) -> Bool {
        guard let ignored = inlineIgnores[line] else { return false }
        return ignored.contains("*") || ignored.contains(ruleID.uppercased())
    }

    public func snippet(at line: Int) -> String {
        guard line >= 1 && line <= lines.count else { return "" }
        let trimmed = lines[line - 1]
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\t", with: " ")
        if trimmed.count > 120 {
            return String(trimmed.prefix(117)) + "..."
        }
        return trimmed
    }

    public func makeFinding(
        rule: any LickableRule,
        node: some SyntaxProtocol,
        messageOverride: String? = nil,
        fixOverride: String? = nil
    ) -> Finding? {
        let loc = location(of: node)
        if isInPreview(line: loc.line) { return nil }
        if isInlineIgnored(ruleID: rule.id, line: loc.line) { return nil }
        return Finding(
            ruleID: rule.id,
            lickID: rule.lickID.rawValue,
            category: rule.category,
            severity: rule.defaultSeverity,
            file: relativePath,
            line: loc.line,
            column: loc.column,
            title: rule.name,
            message: messageOverride ?? rule.summary,
            snippet: snippet(at: loc.line),
            fix: fixOverride ?? rule.fix,
            appleDocRef: rule.appleDocRef
        )
    }

    private static func parseInlineIgnores(lines: [String]) -> [Int: Set<String>] {
        var map: [Int: Set<String>] = [:]
        guard let regex = try? NSRegularExpression(
            pattern: #"//\s*lickable:ignore(-next-line)?(?:\s+([A-Za-z0-9,\-\s]+))?"#
        ) else {
            return map
        }

        for (index, line) in lines.enumerated() {
            let lineNumber = index + 1
            let nsRange = NSRange(line.startIndex..., in: line)
            guard let match = regex.firstMatch(in: line, range: nsRange) else { continue }
            let isNextLine = match.range(at: 1).location != NSNotFound
            let targetLine = isNextLine ? lineNumber + 1 : lineNumber
            var rules: Set<String> = []
            let rulesRange = match.range(at: 2)
            if rulesRange.location != NSNotFound, let r = Range(rulesRange, in: line) {
                let raw = String(line[r])
                let tokens = raw.split { $0 == "," || $0 == " " || $0 == "\t" }
                    .map { $0.trimmingCharacters(in: .whitespaces).uppercased() }
                    .filter { $0.hasPrefix("LK-") }
                if tokens.isEmpty {
                    rules.insert("*")
                } else {
                    rules.formUnion(tokens)
                }
            } else {
                rules.insert("*")
            }
            map[targetLine, default: []].formUnion(rules)
        }
        return map
    }
}

public protocol LickableRule: Sendable {
    var id: String { get }
    var name: String { get }
    var lickID: LickID { get }
    var category: RuleCategory { get }
    var defaultSeverity: RuleSeverity { get }
    var applicability: RuleApplicability { get }
    var appleDocRef: AppleDocRef? { get }
    var summary: String { get }
    var fix: String { get }

    func evaluate(in context: FileContext) -> [Finding]
}
