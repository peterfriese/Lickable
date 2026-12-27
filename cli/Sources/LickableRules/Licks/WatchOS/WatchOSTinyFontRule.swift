import LickableCore
import SwiftSyntax

public struct WatchOSTinyFontRule: LickableRule {
    public let id = "LK-WCH03"
    public let name = "Sub-glanceable .footnote/.caption2 text in watchOS headline hierarchy"
    public let lickID: LickID = .watchos
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .info
    public let applicability = RuleApplicability(requiredPlatform: .watchos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "designing-for-watchos")
    public let summary = "Tiny typography (`.caption2`) is hard to scan during a 2-second wrist raise on Apple Watch."
    public let fix = "Use `.headline`, `.body`, `.title2`, or `.title3` for primary glanceable watchOS metrics and labels."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: WatchOSTinyFontRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: WatchOSTinyFontRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "font",
                      let firstArg = node.arguments.first?.expression,
                      SyntaxHelpers.containsMemberIdentifier(named: "caption2", in: firstArg),
                      let finding = context.makeFinding(rule: rule, node: node) else {
                    return .visitChildren
                }
                findings.append(finding)
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
