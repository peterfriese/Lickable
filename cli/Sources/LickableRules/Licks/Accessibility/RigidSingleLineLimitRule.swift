import SwiftSyntax

public struct RigidSingleLineLimitRule: LickableRule {
    public let id = "LK-X07"
    public let name = "Rigid .lineLimit(1) truncates copy at AX Dynamic Type"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .info
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "typography")
    public let summary = "Hardcoding `.lineLimit(1)` without `.minimumScaleFactor` or Dynamic Type adaptation truncates titles to ellipses at AX2/AX3 sizes."
    public let fix = "Allow natural 2–3 line wrapping (`lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)`) or remove `.lineLimit(1)` on primary titles."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: RigidSingleLineLimitRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: RigidSingleLineLimitRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "lineLimit",
                      let firstArg = node.arguments.first?.expression,
                      let limit = SyntaxHelpers.integerOrDoubleValue(of: firstArg),
                      limit == 1 else {
                    return .visitChildren
                }
                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                if chained.contains("minimumScaleFactor") {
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
