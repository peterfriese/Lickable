import SwiftSyntax

public struct VagueDialogCopyRule: LickableRule {
    public let id = "LK-M01"
    public let name = "Vague non-verb button label inside alert or dialog"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .sheetsAndKeyboard
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "writing")
    public let summary = "Non-cancel alert/dialog buttons labeled \"Yes\", \"Submit\", or \"Proceed\" force users to re-read the message to know what will happen."
    public let fix = "Use a specific verb describing the action (e.g., \"Save Changes\", \"Send Invite\", \"Delete Draft\")."

    private static let vagueLabels: Set<String> = ["yes", "submit", "proceed", "accept"]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: VagueDialogCopyRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: VagueDialogCopyRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Button",
                      SyntaxHelpers.isInsideCall(["alert", "confirmationDialog"], node: node),
                      let firstExpr = node.arguments.first?.expression,
                      let literal = SyntaxHelpers.stringLiteralValue(of: firstExpr) else {
                    return .visitChildren
                }
                if let roleExpr = SyntaxHelpers.argument(labeled: "role", in: node),
                   SyntaxHelpers.containsMemberIdentifier(named: "cancel", in: roleExpr) {
                    return .visitChildren
                }
                let lower = literal.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if VagueDialogCopyRule.vagueLabels.contains(lower),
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
