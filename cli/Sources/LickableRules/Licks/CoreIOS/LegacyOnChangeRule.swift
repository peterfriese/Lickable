import SwiftSyntax

public struct LegacyOnChangeRule: LickableRule {
    public let id = "LK-P06"
    public let name = "Deprecated single-parameter .onChange(of:perform:)"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "The single-parameter `.onChange(of:) { newValue in }` overload is deprecated in iOS 17+."
    public let fix = "Use the iOS 17+ zero-parameter `.onChange(of:) { ... }` or two-parameter `.onChange(of:) { oldValue, newValue in }` overload."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: LegacyOnChangeRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: LegacyOnChangeRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "onChange" else {
                    return .visitChildren
                }
                if SyntaxHelpers.hasArgument(labeled: "perform", in: node) {
                    if let finding = context.makeFinding(rule: rule, node: node) {
                        findings.append(finding)
                    }
                    return .visitChildren
                }
                if let closure = node.trailingClosure,
                   let sig = closure.signature,
                   let paramClause = sig.parameterClause {
                    let count: Int
                    switch paramClause {
                    case .simpleInput(let list):
                        count = list.count
                    case .parameterClause(let clause):
                        count = clause.parameters.count
                    }
                    if count == 1, let finding = context.makeFinding(rule: rule, node: node) {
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
