import SwiftSyntax

public struct FixedFontSizeRule: LickableRule {
    public let id = "LK-S04"
    public let name = "Fixed font size ignores Dynamic Type"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "typography")
    public let summary = "`.system(size:)` hardcodes point sizes and prevents text from scaling with Dynamic Type."
    public let fix = "Replace `.system(size:)` with semantic text styles (`.body`, `.headline`, `.subheadline`) or `Font.custom(_:size:relativeTo:)` / `@ScaledMetric`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: FixedFontSizeRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: FixedFontSizeRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "system",
                      SyntaxHelpers.hasArgument(labeled: "size", in: node) else {
                    return .visitChildren
                }
                // Check that this is either inside .font(...) or called on Font
                let baseText = node.calledExpression.as(MemberAccessExprSyntax.self)?.base?.trimmedDescription ?? ""
                let inFont = baseText == "Font" || SyntaxHelpers.isInsideCall(["font"], node: node)
                if inFont, let finding = context.makeFinding(rule: rule, node: node) {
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
