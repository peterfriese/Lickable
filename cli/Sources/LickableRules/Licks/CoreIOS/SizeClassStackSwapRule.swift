import SwiftSyntax

public struct SizeClassStackSwapRule: LickableRule {
    public let id = "LK-A02"
    public let name = "State-destroying VStack/HStack branch on horizontalSizeClass"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "app-resizability")
    public let summary = "Branching `if horizontalSizeClass == .compact { VStack } else { HStack }` destroys child `@State` and causes jarring jumps during rotation, Split View, or fold/unfold."
    public let fix = "Use `AnyLayout` switching between `VStackLayout` and `HStackLayout` so SwiftUI preserves child identity and animates smoothly."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: SizeClassStackSwapRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: SizeClassStackSwapRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: IfExprSyntax) -> SyntaxVisitorContinueKind {
                let condText = node.conditions.trimmedDescription
                guard condText.contains("horizontalSizeClass") || condText.contains("isAccessibilitySize") else {
                    return .visitChildren
                }
                guard let elseBody = node.elseBody else { return .visitChildren }

                let thenText = node.body.trimmedDescription
                let elseText = elseBody.trimmedDescription
                if thenText.contains("AnyLayout") || elseText.contains("AnyLayout") {
                    return .visitChildren
                }

                let thenHasV = SyntaxHelpers.containsDescendantCall(named: ["VStack"], in: node.body)
                let thenHasH = SyntaxHelpers.containsDescendantCall(named: ["HStack"], in: node.body)
                let elseHasV = SyntaxHelpers.containsDescendantCall(named: ["VStack"], in: elseBody)
                let elseHasH = SyntaxHelpers.containsDescendantCall(named: ["HStack"], in: elseBody)

                if ((thenHasV && elseHasH) || (thenHasH && elseHasV)),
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
