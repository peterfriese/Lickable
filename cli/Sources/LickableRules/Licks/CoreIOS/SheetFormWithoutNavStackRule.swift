import SwiftSyntax

public struct SheetFormWithoutNavStackRule: LickableRule {
    public let id = "LK-K03"
    public let name = "Sheet Form missing enclosing NavigationStack"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .sheetsAndKeyboard
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "sheets")
    public let summary = "Presenting a `Form` inside `.sheet` without an enclosing `NavigationStack` prevents canonical top-bar `.cancellationAction` / `.confirmationAction` placement."
    public let fix = "Wrap the sheet's `Form` inside a `NavigationStack` with `.navigationTitle(...)` and top-bar Cancel/Save `ToolbarItem`s."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: SheetFormWithoutNavStackRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: SheetFormWithoutNavStackRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "sheet",
                      let closure = node.trailingClosure ?? node.additionalTrailingClosures.last?.closure else {
                    return .visitChildren
                }
                let hasForm = SyntaxHelpers.containsDescendantCall(named: ["Form"], in: closure)
                let hasNavStack = SyntaxHelpers.containsDescendantCall(named: ["NavigationStack"], in: closure)
                if hasForm && !hasNavStack, let finding = context.makeFinding(rule: rule, node: node) {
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
