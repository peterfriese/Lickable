import SwiftSyntax

public struct UnstableSelfForEachRule: LickableRule {
    public let id = "LK-P03"
    public let name = "ForEach with id: \\.self on dynamic collection"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .info
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "`ForEach(..., id: \\.self)` breaks animations and causes duplicate-ID collisions when used on mutable models or non-unique strings."
    public let fix = "Prefer `Identifiable` models with a stable persistent `id` (keep `id: \\.self` strictly for constant ranges or `CaseIterable` enums)."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: UnstableSelfForEachRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: UnstableSelfForEachRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "ForEach",
                      let firstExpr = node.arguments.first?.expression,
                      let idExpr = SyntaxHelpers.argument(labeled: "id", in: node) else {
                    return .visitChildren
                }
                guard idExpr.trimmedDescription == #"\.self"# else {
                    return .visitChildren
                }

                let collectionText = firstExpr.trimmedDescription
                // Exclude constant ranges (0..<5) and enum .allCases
                if collectionText.contains("..<")
                    || collectionText.contains("...")
                    || collectionText.hasSuffix(".allCases")
                    || firstExpr.is(ArrayExprSyntax.self) {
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
