import SwiftSyntax

public struct AnyViewInCollectionRule: LickableRule {
    public let id = "LK-P02"
    public let name = "AnyView type erasure inside ForEach/List"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "Using `AnyView` inside `ForEach` or `List` breaks SwiftUI's structural identity diffing and degrades scrolling performance."
    public let fix = "Use `@ViewBuilder` with `switch` / `if-else`, `Group`, or generic view types instead of `AnyView`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: AnyViewInCollectionRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: AnyViewInCollectionRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "AnyView",
                      SyntaxHelpers.isInsideCall(["ForEach", "List"], node: node) else {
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
