import SwiftSyntax

public struct VerboseTabLabelRule: LickableRule {
    public let id = "LK-M02"
    public let name = "Multi-word tab bar label"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "tab-bars")
    public let summary = "Tab bar labels longer than two words truncate awkwardly on compact iPhone widths and at Dynamic Type scales."
    public let fix = "Shorten tab labels to 1 concise noun (e.g., \"Library\", \"Activity\", \"Settings\")."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: VerboseTabLabelRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: VerboseTabLabelRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                let name = SyntaxHelpers.calleeName(of: node)
                let isTabCall = name == "Tab"
                let isLabelInTabItem = (name == "Label" || name == "Text")
                    && SyntaxHelpers.isInsideCall(["tabItem"], node: node)
                guard isTabCall || isLabelInTabItem,
                      let firstExpr = node.arguments.first?.expression,
                      let literal = SyntaxHelpers.stringLiteralValue(of: firstExpr) else {
                    return .visitChildren
                }
                let words = literal.split { $0.isWhitespace }.filter { !$0.isEmpty }
                if words.count >= 3, let finding = context.makeFinding(rule: rule, node: node) {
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
