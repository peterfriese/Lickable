import SwiftSyntax

public struct PlainButtonStyleRule: LickableRule {
    public let id = "LK-S06"
    public let name = "Plain button style without explicit hit shape"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "buttons")
    public let summary = "`.buttonStyle(.plain)` strips list highlight feedback and can shrink hit targets to non-transparent pixels when `.contentShape(...)` is missing."
    public let fix = "Inside `List`, prefer standard `Button`/`NavigationLink` rows; otherwise attach `.contentShape(Rectangle())` and ensure a >=44pt hit target."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: PlainButtonStyleRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: PlainButtonStyleRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "buttonStyle",
                      let firstArg = node.arguments.first?.expression.as(MemberAccessExprSyntax.self),
                      firstArg.declName.baseName.text == "plain" else {
                    return .visitChildren
                }

                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                let inList = SyntaxHelpers.isInsideCall(["List"], node: node)

                // If outside a List and .contentShape is explicitly set, allow it cleanly.
                if !inList && chained.contains("contentShape") {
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
