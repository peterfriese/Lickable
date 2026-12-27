import SwiftSyntax

public struct UnscaledCustomFontRule: LickableRule {
    public let id = "LK-T03"
    public let name = "Font.custom(_:size:) missing relativeTo: Dynamic Type scaling"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "typography")
    public let summary = "`Font.custom(_:size:)` without `relativeTo:` fixes the point size and stops scaling with Dynamic Type."
    public let fix = "Use `Font.custom(\"MyFont\", size: 17, relativeTo: .body)` so custom typography scales proportionally with Dynamic Type."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: UnscaledCustomFontRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: UnscaledCustomFontRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "custom",
                      SyntaxHelpers.hasArgument(labeled: "size", in: node) else {
                    return .visitChildren
                }
                if SyntaxHelpers.hasArgument(labeled: "relativeTo", in: node) {
                    return .visitChildren
                }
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
