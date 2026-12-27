import SwiftSyntax

public struct InlineTipFooterRule: LickableRule {
    public let id = "LK-R01"
    public let name = "Inline dismissible Tip footer chrome"
    public let lickID: LickID = .restraint
    public let category: RuleCategory = .restraint
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "onboarding")
    public let summary = "Inline `\"Tip: ...\"` helper footers or dismissible `\"Got it\"` banners inside lists/sections add unrequested chrome that violates the Cupertino Restraint Rule."
    public let fix = "Remove the inline tip footer and let standard Apple affordances speak for themselves (or use native `TipKit` sparingly if an unfamiliar power feature genuinely requires onboarding)."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: InlineTipFooterRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: InlineTipFooterRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                let name = SyntaxHelpers.calleeName(of: node)
                guard name == "Text" || name == "Label",
                      let firstArg = node.arguments.first?.expression,
                      let literal = SyntaxHelpers.stringLiteralValue(of: firstArg) else {
                    return .visitChildren
                }

                let trimmed = literal.trimmingCharacters(in: .whitespacesAndNewlines)
                let lower = trimmed.lowercased()

                // Avoid false positives on dining/payment apps like "Tip: $5.00" or "Tip: 15%"
                let isCurrencyOrPercentTip = lower.hasPrefix("tip:") &&
                    (lower.contains("$") || lower.contains("€") || lower.contains("£") || lower.contains("%"))
                if isCurrencyOrPercentTip {
                    return .visitChildren
                }

                let looksLikeInstructionalTip = (lower.hasPrefix("tip:") && (
                    lower.contains("swipe") || lower.contains("tap") || lower.contains("hold")
                    || lower.contains("drag") || lower.contains("press") || lower.contains("got it")
                    || lower.contains("pull") || lower.contains("double")
                )) || (lower.hasPrefix("pro tip:"))

                let inListOrSection = SyntaxHelpers.isInsideCall(["List", "Section", "Form", "VStack"], node: node)

                if looksLikeInstructionalTip && inListOrSection,
                   let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
