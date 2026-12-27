import SwiftSyntax

public struct TapGestureInsteadOfButtonRule: LickableRule {
    public let id = "LK-X05"
    public let name = ".onTapGesture used instead of accessible Button"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "accessibility")
    public let summary = "Using single-tap `.onTapGesture` on `Text`, `Image`, or stacks omits VoiceOver button traits, keyboard focus, and native press highlights."
    public let fix = "Replace single-tap `.onTapGesture` with a native `Button { ... } label: { ... }` (multi-tap gestures like `count: 2` remain valid)."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: TapGestureInsteadOfButtonRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: TapGestureInsteadOfButtonRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "onTapGesture" else {
                    return .visitChildren
                }
                // Allow multi-tap (e.g., count: 2 double-tap to zoom)
                if let countExpr = SyntaxHelpers.argument(labeled: "count", in: node),
                   let count = SyntaxHelpers.integerOrDoubleValue(of: countExpr),
                   count >= 2 {
                    return .visitChildren
                }
                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                if chained.contains("accessibilityAddTraits") {
                    return .visitChildren
                }
                if let finding = context.makeFinding(rule: rule, node: node) {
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
