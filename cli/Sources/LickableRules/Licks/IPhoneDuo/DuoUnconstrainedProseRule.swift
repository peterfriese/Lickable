import SwiftSyntax

public struct DuoUnconstrainedProseRule: LickableRule {
    public let id = "LK-D01"
    public let name = "Unconstrained long-form ScrollView width on unfolded canvas"
    public let lickID: LickID = .iphoneDuo
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .info
    public let applicability = RuleApplicability(requiresIPhoneDuo: true)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "swiftui-iphone-duo")
    public let summary = "Full-width single-column editorial/reading `ScrollView` content stretches past optimal 65–75ch line lengths on unfolded iPhone Duo and regular-width iPad canvases."
    public let fix = "Constrain reading/detail prose containers with a readable `.frame(maxWidth: 680)` centered on wide canvases, or adopt a two-column split layout."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: DuoUnconstrainedProseRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: DuoUnconstrainedProseRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                let lowerName = node.name.text.lowercased()
                guard lowerName.contains("detail")
                    || lowerName.contains("article")
                    || lowerName.contains("reader")
                    || lowerName.contains("post") else {
                    return .visitChildren
                }
                let text = node.trimmedDescription
                let hasScroll = SyntaxHelpers.containsDescendantCall(named: ["ScrollView"], in: node)
                let hasMaxWidth = text.contains("maxWidth:") && !text.contains("maxWidth: .infinity")
                let hasContainerFrame = text.contains("containerRelativeFrame")
                let hasMultiColumn = text.contains("NavigationSplitView") || text.contains("ArrangementView")

                if hasScroll && !hasMaxWidth && !hasContainerFrame && !hasMultiColumn,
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
