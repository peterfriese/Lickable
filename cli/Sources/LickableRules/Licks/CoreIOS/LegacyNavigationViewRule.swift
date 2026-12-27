import SwiftSyntax

public struct LegacyNavigationViewRule: LickableRule {
    public let id = "LK-P05"
    public let name = "Deprecated NavigationView container"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "navigation-and-search", skill: "swiftui-specialist")
    public let summary = "`NavigationView` is deprecated and breaks modern split-column behavior, programmatic navigation, and Liquid Glass toolbar transitions."
    public let fix = "Replace `NavigationView` with `NavigationStack` (single column) or `NavigationSplitView` (multi-column)."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: LegacyNavigationViewRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: LegacyNavigationViewRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if SyntaxHelpers.calleeName(of: node) == "NavigationView",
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
