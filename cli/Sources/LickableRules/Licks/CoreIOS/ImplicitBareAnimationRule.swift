import SwiftSyntax

public struct ImplicitBareAnimationRule: LickableRule {
    public let id = "LK-P01"
    public let name = "Deprecated implicit .animation(_:) without value:"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "Unscoped `.animation(_:)` without `value:` animates unrelated layout changes (such as initial hydration or rotation) and causes visual jumps."
    public let fix = "Scope animations explicitly with `.animation(.snappy, value: state)` or wrap mutations in `withAnimation(.snappy) { ... }`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: ImplicitBareAnimationRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: ImplicitBareAnimationRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "animation",
                      node.calledExpression.is(MemberAccessExprSyntax.self) else {
                    return .visitChildren
                }
                // Closure-based .animation(_:body:) is modern (iOS 17+); ignore if trailingClosure or body: is present.
                if node.trailingClosure != nil || SyntaxHelpers.hasArgument(labeled: "body", in: node) {
                    return .visitChildren
                }
                let hasValueArg = SyntaxHelpers.hasArgument(labeled: "value", in: node)
                if !hasValueArg && node.arguments.count == 1,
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
