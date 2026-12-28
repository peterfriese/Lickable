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

                // If outside a List and .contentShape is explicitly set on the Button chain
                // or inside the Button's label closure, allow it cleanly.
                if !inList && (chained.contains("contentShape") || Self.hasContentShapeInButtonLabel(node: node)) {
                    return .visitChildren
                }

                if let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }

            private static func hasContentShapeInButtonLabel(node: FunctionCallExprSyntax) -> Bool {
                var expr: ExprSyntax? = node.calledExpression.as(MemberAccessExprSyntax.self)?.base
                while let current = expr {
                    if let call = current.as(FunctionCallExprSyntax.self) {
                        if SyntaxHelpers.calleeName(of: call) == "Button" {
                            return buttonLabelContainsContentShape(in: call)
                        }
                        expr = call.calledExpression.as(MemberAccessExprSyntax.self)?.base
                    } else if let member = current.as(MemberAccessExprSyntax.self) {
                        expr = member.base
                    } else {
                        return false
                    }
                }
                return false
            }

            private static func buttonLabelContainsContentShape(in buttonCall: FunctionCallExprSyntax) -> Bool {
                if let labelTrailing = buttonCall.additionalTrailingClosures.first(where: { $0.label.text == "label" }) {
                    return SyntaxHelpers.containsDescendantCall(named: ["contentShape"], in: labelTrailing.closure)
                }
                if let labelArg = SyntaxHelpers.argument(labeled: "label", in: buttonCall) {
                    return SyntaxHelpers.containsDescendantCall(named: ["contentShape"], in: labelArg)
                }
                let hasActionOrIntentArg = buttonCall.arguments.contains { arg in
                    arg.label?.text == "action" || arg.label?.text == "intent"
                }
                if hasActionOrIntentArg, let trailing = buttonCall.trailingClosure {
                    return SyntaxHelpers.containsDescendantCall(named: ["contentShape"], in: trailing)
                }
                return false
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
