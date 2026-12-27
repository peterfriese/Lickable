import SwiftSyntax

public struct DestructiveActionRoleRule: LickableRule {
    public let id = "LK-K02"
    public let name = "Alert/dialog destructive button missing role or verb label"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .sheetsAndKeyboard
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "alerts")
    public let summary = "Destructive buttons in `.alert` / `.confirmationDialog` should declare `role: .destructive` and use specific verbs (e.g., \"Delete Note\") instead of vague \"OK\" or \"Yes\"."
    public let fix = "Pass `role: .destructive` and use a clear verb-specific title (e.g., `Button(\"Delete Item\", role: .destructive)`)."

    private static let destructiveWords = ["delete", "remove", "erase", "discard", "clear", "reset", "destroy"]
    private static let vagueLabels: Set<String> = ["ok", "yes", "confirm", "continue"]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: DestructiveActionRoleRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: DestructiveActionRoleRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Button",
                      SyntaxHelpers.isInsideCall(["alert", "confirmationDialog"], node: node) else {
                    return .visitChildren
                }
                guard let firstExpr = node.arguments.first?.expression,
                      let label = SyntaxHelpers.stringLiteralValue(of: firstExpr) else {
                    return .visitChildren
                }
                let lower = label.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let roleExpr = SyntaxHelpers.argument(labeled: "role", in: node)
                let isDestructiveRole = roleExpr.map {
                    SyntaxHelpers.containsMemberIdentifier(named: "destructive", in: $0)
                } ?? false
                let isCancelRole = roleExpr.map {
                    SyntaxHelpers.containsMemberIdentifier(named: "cancel", in: $0)
                } ?? false

                if isCancelRole { return .visitChildren }

                // Case 1: Destructive word in button label, but missing role: .destructive
                let hasDestructiveWord = DestructiveActionRoleRule.destructiveWords.contains { lower.contains($0) }
                if hasDestructiveWord && !isDestructiveRole {
                    if let finding = context.makeFinding(
                        rule: rule,
                        node: node,
                        messageOverride: "Button \"\(label)\" inside alert/dialog implies a destructive action but omits `role: .destructive`."
                    ) {
                        findings.append(finding)
                    }
                    return .visitChildren
                }

                // Case 2: Marked role: .destructive but uses vague "OK" / "Yes" copy
                if isDestructiveRole && DestructiveActionRoleRule.vagueLabels.contains(lower) {
                    if let finding = context.makeFinding(
                        rule: rule,
                        node: node,
                        messageOverride: "Destructive button uses vague label \"\(label)\" instead of a specific verb."
                    ) {
                        findings.append(finding)
                    }
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
