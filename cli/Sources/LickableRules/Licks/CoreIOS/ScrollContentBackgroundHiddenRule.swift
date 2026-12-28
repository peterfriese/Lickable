import SwiftSyntax

public struct ScrollContentBackgroundHiddenRule: LickableRule {
    public let id = "LK-S01"
    public let name = "Stripped list/form semantic background"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "lists-and-tables")
    public let summary = "`.scrollContentBackground(.hidden)` strips native semantic list/form surfaces and breaks Dark Mode / Elevated Dark contrast."
    public let fix = "Remove `.scrollContentBackground(.hidden)` and rely on `List(.insetGrouped)` or `Form` semantic surfaces unless this view is a documented BRAND.md Signature Moment."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: ScrollContentBackgroundHiddenRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: ScrollContentBackgroundHiddenRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "scrollContentBackground",
                      let firstArg = node.arguments.first?.expression.as(MemberAccessExprSyntax.self),
                      firstArg.declName.baseName.text == "hidden" else {
                    return .visitChildren
                }
                if Self.isAttachedToTextEditor(node: node) {
                    return .visitChildren
                }
                if let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }

            private static func isAttachedToTextEditor(node: FunctionCallExprSyntax) -> Bool {
                var expr: ExprSyntax? = node.calledExpression.as(MemberAccessExprSyntax.self)?.base
                while let current = expr {
                    if let call = current.as(FunctionCallExprSyntax.self) {
                        if SyntaxHelpers.calleeName(of: call) == "TextEditor" {
                            return true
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
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
