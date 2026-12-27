import SwiftSyntax

public struct DuoRigidSplitRule: LickableRule {
    public let id = "LK-D02"
    public let name = "Rigid side-by-side HStack split without adaptive reflow"
    public let lickID: LickID = .iphoneDuo
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(requiresIPhoneDuo: true)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "split-views", skill: "swiftui-iphone-duo")
    public let summary = "Side-by-side `HStack` panels hosting two `ScrollView`/`List` columns crush content when iPhone Duo folds to its compact cover display."
    public let fix = "Use `NavigationSplitView`, `ArrangementView`, or `AnyLayout` (`HStackLayout` ↔ `VStackLayout`) so columns adapt smoothly across fold/unfold."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: DuoRigidSplitRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: DuoRigidSplitRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "HStack",
                      let closure = node.trailingClosure else {
                    return .visitChildren
                }
                let scrollCount = SyntaxHelpers.countDescendantCalls(named: "ScrollView", in: closure)
                    + SyntaxHelpers.countDescendantCalls(named: "List", in: closure)
                if scrollCount >= 2, let finding = context.makeFinding(rule: rule, node: node) {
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
