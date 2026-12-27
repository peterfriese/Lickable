import SwiftSyntax

public struct SearchableMissingEmptyStateRule: LickableRule {
    public let id = "LK-K04"
    public let name = "Searchable view missing ContentUnavailableView empty state"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .info
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "searching")
    public let summary = "Views using `.searchable(...)` should render `ContentUnavailableView.search(text:)` when no items match instead of leaving a blank list."
    public let fix = "Add an empty-search overlay or branch rendering `ContentUnavailableView.search(text: query)`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: SearchableMissingEmptyStateRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: SearchableMissingEmptyStateRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                let isView = node.inheritanceClause?.inheritedTypes.contains {
                    let t = $0.type.trimmedDescription
                    return t == "View" || t.hasSuffix(".View")
                } ?? false
                guard isView else { return .visitChildren }

                let text = node.trimmedDescription
                guard text.contains(".searchable(") else { return .visitChildren }
                if !text.contains("ContentUnavailableView"),
                   let finding = context.makeFinding(rule: rule, node: node.name) {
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
