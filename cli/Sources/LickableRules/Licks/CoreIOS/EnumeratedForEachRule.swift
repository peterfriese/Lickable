import SwiftSyntax

public struct EnumeratedForEachRule: LickableRule {
    public let id = "LK-S11"
    public let name = "Index-keyed ForEach via enumerated()"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "Using `enumerated()` offsets as `ForEach` identity breaks insertion/deletion animations and leaks row state."
    public let fix = "Conform data models to `Identifiable` with stable persistent IDs and pass them directly to `ForEach`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: EnumeratedForEachRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: EnumeratedForEachRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "ForEach",
                      let firstArg = node.arguments.first?.expression else {
                    return .visitChildren
                }
                if SyntaxHelpers.containsDescendantCall(named: ["enumerated"], in: firstArg),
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
