import SwiftSyntax

public struct UncombinedComplexRowRule: LickableRule {
    public let id = "LK-X06"
    public let name = "Multi-element custom card/row missing VoiceOver grouping"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .info
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "accessibility")
    public let summary = "Custom card views containing 4+ child `Text`/`Image` elements without `.accessibilityElement(children: .combine)` fragment VoiceOver swipe navigation."
    public let fix = "Group related card/row content with `.accessibilityElement(children: .combine)` and expose secondary actions via `.accessibilityAction(named:)`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: UncombinedComplexRowRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: UncombinedComplexRowRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                let lowerName = node.name.text.lowercased()
                guard lowerName.contains("card") || lowerName.contains("row") else {
                    return .visitChildren
                }
                let textCount = SyntaxHelpers.countDescendantCalls(named: "Text", in: node)
                let imageCount = SyntaxHelpers.countDescendantCalls(named: "Image", in: node)
                let hasGrouping = SyntaxHelpers.containsDescendantCall(
                    named: ["accessibilityElement", "accessibilityRepresentation"],
                    in: node
                )
                if (textCount + imageCount) >= 5 && !hasGrouping,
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
