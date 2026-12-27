import SwiftSyntax

public struct CenteredMediaRowRule: LickableRule {
    public let id = "LK-T01"
    public let name = "Vertically centered HStack on multi-line media row"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .info
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "lists-and-tables")
    public let summary = "Default-centered `HStack` rows with leading `Image`/`AsyncImage` and a multi-line `VStack` drift awkwardly as titles wrap at Large/AX Dynamic Type."
    public let fix = "Use `HStack(alignment: .top, spacing: ...)` so thumbnails and leading artwork stay anchored to the title line."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: CenteredMediaRowRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: CenteredMediaRowRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "HStack",
                      SyntaxHelpers.isInsideCall(["List", "ForEach"], node: node),
                      let closure = node.trailingClosure else {
                    return .visitChildren
                }

                // Check if alignment is already .top or .firstTextBaseline
                if let alignExpr = SyntaxHelpers.argument(labeled: "alignment", in: node) {
                    if SyntaxHelpers.containsMemberIdentifier(named: "top", in: alignExpr)
                        || SyntaxHelpers.containsMemberIdentifier(named: "firstTextBaseline", in: alignExpr) {
                        return .visitChildren
                    }
                }

                let hasMedia = SyntaxHelpers.containsDescendantCall(named: ["Image", "AsyncImage"], in: closure)
                let hasVStack = SyntaxHelpers.containsDescendantCall(named: ["VStack"], in: closure)
                let textCount = SyntaxHelpers.countDescendantCalls(named: "Text", in: closure)

                if hasMedia && hasVStack && textCount >= 2,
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
