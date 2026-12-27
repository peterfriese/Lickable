import SwiftSyntax

public struct HardcodedBezelOffsetRule: LickableRule {
    public let id = "LK-S13"
    public let name = "Hardcoded bezel/home-indicator safe-area offset"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "app-resizability")
    public let summary = "Hardcoding top/bottom bezel or home-indicator magic offsets (34, 47, 54, 59pt) breaks across devices, iPad, Dynamic Island variants, and iPhone Duo."
    public let fix = "Respect safe areas automatically and use `.safeAreaPadding(...)` or `.safeAreaInset(...)` instead of magic point constants."

    private static let bezelMagicValues: Set<Int> = [34, 47, 54, 59]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: HardcodedBezelOffsetRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: HardcodedBezelOffsetRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard let name = SyntaxHelpers.calleeName(of: node) else {
                    return .visitChildren
                }
                guard SyntaxHelpers.isInsideViewStruct(node: node) else {
                    return .visitChildren
                }

                if name == "padding" && node.arguments.count >= 2 {
                    let args = Array(node.arguments)
                    let edgeExpr = args[0].expression
                    let valExpr = args[1].expression
                    let isTopOrBottom = SyntaxHelpers.containsMemberIdentifier(named: "top", in: edgeExpr)
                        || SyntaxHelpers.containsMemberIdentifier(named: "bottom", in: edgeExpr)
                    if isTopOrBottom,
                       let value = SyntaxHelpers.integerOrDoubleValue(of: valExpr),
                       HardcodedBezelOffsetRule.bezelMagicValues.contains(Int(abs(value))),
                       let finding = context.makeFinding(rule: rule, node: node) {
                        findings.append(finding)
                    }
                } else if name == "offset",
                          let yExpr = SyntaxHelpers.argument(labeled: "y", in: node),
                          let value = SyntaxHelpers.integerOrDoubleValue(of: yExpr),
                          HardcodedBezelOffsetRule.bezelMagicValues.contains(Int(abs(value))),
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
