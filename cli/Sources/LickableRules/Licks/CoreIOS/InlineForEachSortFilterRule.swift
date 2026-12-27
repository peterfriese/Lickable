import SwiftSyntax

public struct InlineForEachSortFilterRule: LickableRule {
    public let id = "LK-P04"
    public let name = "Inline .filter() or .sorted() inside ForEach"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "Calling `.filter` or `.sorted` directly inside `ForEach(...)` recomputes and reallocates the collection on every SwiftUI body pass."
    public let fix = "Precompute and cache the filtered/sorted collection in your `@Observable` model or update it only when inputs change."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: InlineForEachSortFilterRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: InlineForEachSortFilterRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "ForEach",
                      let firstArg = node.arguments.first?.expression else {
                    return .visitChildren
                }
                if SyntaxHelpers.containsDescendantCall(named: ["filter", "sorted"], in: firstArg),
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
