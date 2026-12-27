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

            private let rowStackNames: Set<String> = [
                "HStack", "HStackLayout", "VStack", "VStackLayout",
            ]
            private let nonLeafContainerNames: Set<String> = [
                "List", "Form", "NavigationStack", "NavigationSplitView", "NavigationView",
                "TabView", "ScrollView", "ForEach", "Section", "LazyVGrid", "LazyHGrid",
                "LazyVStack", "LazyHStack", "Button", "NavigationLink", "ToolbarItem",
                "ToolbarItemGroup", "GlassEffectContainer", "AsyncImage", "Picker", "Toggle",
            ]

            init(rule: UncombinedComplexRowRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                let lowerName = node.name.text.lowercased()
                if lowerName.contains("card") || lowerName.contains("row") {
                    let textCount = SyntaxHelpers.countDescendantCalls(named: "Text", in: node)
                    let imageCount = SyntaxHelpers.countDescendantCalls(named: "Image", in: node)
                    let hasGrouping = SyntaxHelpers.containsDescendantCall(
                        named: ["accessibilityElement", "accessibilityRepresentation"],
                        in: node
                    )
                    if (textCount + imageCount) >= 4 && !hasGrouping,
                       let finding = context.makeFinding(rule: rule, node: node.name) {
                        findings.append(finding)
                        return .skipChildren
                    }
                }
                return .visitChildren
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard let name = SyntaxHelpers.calleeName(of: node),
                      rowStackNames.contains(name),
                      node.trailingClosure != nil else {
                    return .visitChildren
                }

                // Skip outer page/screen layout stacks that contain structural or interactive containers
                if SyntaxHelpers.containsDescendantCall(named: nonLeafContainerNames, in: node) {
                    return .visitChildren
                }

                let textCount = SyntaxHelpers.countDescendantCalls(named: "Text", in: node)
                let imageCount = SyntaxHelpers.countDescendantCalls(named: "Image", in: node)
                guard textCount >= 2 && (textCount + imageCount) >= 4 else {
                    return .visitChildren
                }

                // Exempt if `.accessibilityElement` or `.accessibilityRepresentation` is applied
                // inside this stack or on its enclosing modifier chain.
                let chainedMods = SyntaxHelpers.chainedModifierNames(around: node)
                if SyntaxHelpers.containsDescendantCall(
                    named: ["accessibilityElement", "accessibilityRepresentation"],
                    in: node
                ) || chainedMods.contains("accessibilityElement") || chainedMods.contains("accessibilityRepresentation") {
                    return .skipChildren
                }

                if let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                    return .skipChildren
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
