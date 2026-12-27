import SwiftSyntax

public struct UppercaseTextCaseRule: LickableRule {
    public let id = "LK-M03"
    public let name = "Forced .textCase(.uppercase) hurts localization"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .info
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "writing", skill: "swiftui-specialist")
    public let summary = "Forcing `.textCase(.uppercase)` overrides locale-specific capitalization rules and reduces scan legibility."
    public let fix = "Let SwiftUI and your String Catalog control casing naturally (reserve `.textCase(nil)` for preserving sentence case in section headers)."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: UppercaseTextCaseRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: UppercaseTextCaseRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "textCase",
                      let firstArg = node.arguments.first?.expression,
                      SyntaxHelpers.containsMemberIdentifier(named: "uppercase", in: firstArg),
                      let finding = context.makeFinding(rule: rule, node: node) else {
                    return .visitChildren
                }
                findings.append(finding)
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
