import SwiftSyntax

public struct RedundantAccessibilityNounRule: LickableRule {
    public let id = "LK-M04"
    public let name = "Redundant UI control type word in .accessibilityLabel"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "accessibility")
    public let summary = "Including words like \"button\", \"icon\", or \"image\" in `.accessibilityLabel` causes VoiceOver to speak \"Favorite button, button\"."
    public let fix = "Describe only the purpose (e.g., `.accessibilityLabel(\"Favorite\")`) and let SwiftUI's accessibility trait announce the control type."

    private static let redundantSuffixes = [" button", " icon", " image", " toggle", " switch"]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: RedundantAccessibilityNounRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: RedundantAccessibilityNounRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "accessibilityLabel",
                      let firstArg = node.arguments.first?.expression,
                      let literal = SyntaxHelpers.stringLiteralValue(of: firstArg) else {
                    return .visitChildren
                }
                let lower = literal.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if RedundantAccessibilityNounRule.redundantSuffixes.contains(where: { lower.hasSuffix($0) }),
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
