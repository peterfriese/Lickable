import SwiftSyntax

public struct OfflineBadgeRestraintRule: LickableRule {
    public let id = "LK-R02"
    public let name = "Persistent Offline toolbar badge on offline-first app"
    public let lickID: LickID = .restraint
    public let category: RuleCategory = .restraint
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(requiresOfflineFirst: true)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "toolbars")
    public let summary = "PRODUCT.md declares `offline_posture: offline-first`: persistent global `Offline` toolbar badges add visual anxiety on screens that work locally by default."
    public let fix = "Remove the persistent toolbar Offline badge and surface connectivity errors only at the moment a user-initiated online action fails."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: OfflineBadgeRestraintRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: OfflineBadgeRestraintRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                let name = SyntaxHelpers.calleeName(of: node)
                guard name == "Text" || name == "Label",
                      let firstArg = node.arguments.first?.expression,
                      let literal = SyntaxHelpers.stringLiteralValue(of: firstArg) else {
                    return .visitChildren
                }

                let lower = literal.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                // Ignore legitimate feature titles like "Offline Downloads" or "Offline Reading"
                let isStatusBadgeCopy = lower == "offline"
                    || lower == "offline mode"
                    || lower == "you are offline"
                    || lower == "no internet"
                    || lower == "no connection"
                guard isStatusBadgeCopy else { return .visitChildren }

                // Scope to toolbar / ToolbarItem / overlay status chrome
                let inToolbarOrChrome = SyntaxHelpers.isInsideCall(
                    ["toolbar", "ToolbarItem", "ToolbarItemGroup", "safeAreaInset"],
                    node: node
                )
                if inToolbarOrChrome, let finding = context.makeFinding(rule: rule, node: node) {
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
