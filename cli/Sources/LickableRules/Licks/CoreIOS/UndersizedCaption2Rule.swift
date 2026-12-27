import SwiftSyntax

public struct UndersizedCaption2Rule: LickableRule {
    public let id = "LK-S05"
    public let name = "Undersized .caption2 typography"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "typography")
    public let summary = "`.caption2` starts at 11pt and reduces legibility when used on interactive controls or primary metadata."
    public let fix = "Prefer `.footnote`, `.caption`, or `.subheadline` for controls and readable metadata."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: UndersizedCaption2Rule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: UndersizedCaption2Rule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "font",
                      let firstArg = node.arguments.first?.expression else {
                    return .visitChildren
                }
                if SyntaxHelpers.containsMemberIdentifier(named: "caption2", in: firstArg),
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
