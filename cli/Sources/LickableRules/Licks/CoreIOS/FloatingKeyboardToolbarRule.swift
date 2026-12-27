import SwiftSyntax

public struct FloatingKeyboardToolbarRule: LickableRule {
    public let id = "LK-S02"
    public let name = "Floating keyboard toolbar pill"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .sheetsAndKeyboard
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(
        higTopic: "toolbars",
        xcodeDoc: "SwiftUI-New-Toolbar-Features.md"
    )
    public let summary = "`ToolbarItemGroup(placement: .keyboard)` adds redundant chrome and collides with sheet chrome and Liquid Glass accessories."
    public let fix = "Use `.scrollDismissesKeyboard(.interactively)`, `.submitLabel(.done)` / `.onSubmit`, and canonical top-bar `.confirmationAction` instead."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: FloatingKeyboardToolbarRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: FloatingKeyboardToolbarRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                let name = SyntaxHelpers.calleeName(of: node)
                guard name == "ToolbarItemGroup" || name == "ToolbarItem",
                      let placementExpr = SyntaxHelpers.argument(labeled: "placement", in: node),
                      let member = placementExpr.as(MemberAccessExprSyntax.self),
                      member.declName.baseName.text == "keyboard" else {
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
