import LickableCore
import SwiftSyntax

public struct GlassOnContentRule: LickableRule {
    public let id = "LK-G01"
    public let name = "Liquid Glass applied to scrolling content/list rows"
    public let lickID: LickID = .liquidGlass
    public let category: RuleCategory = .liquidGlass
    public let defaultSeverity: RuleSeverity = .error
    public let applicability = RuleApplicability(minIOSVersion: SemanticVersion(major: 26, minor: 0))
    public let appleDocRef: AppleDocRef? = AppleDocRef(
        higTopic: "materials",
        xcodeDoc: "SwiftUI-Implementing-Liquid-Glass-Design.md",
        skill: "swiftui-liquid-glass"
    )
    public let summary = "`.glassEffect(...)` belongs strictly on floating navigation/control layers — never on `List` rows, `Form` sections, or scrolling content cells."
    public let fix = "Remove `.glassEffect(...)` from content rows and use solid semantic surfaces (`Color(.secondarySystemGroupedBackground)`)."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: GlassOnContentRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: GlassOnContentRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "glassEffect" else {
                    return .visitChildren
                }
                let parents = SyntaxHelpers.enclosingCallNames(for: node)
                // Exempt if enclosed inside an overlay, safeAreaInset, or toolbar
                let floatingBoundary: Set<String> = ["overlay", "safeAreaInset", "toolbar", "ToolbarItem", "GlassEffectContainer"]
                let contentContainers: Set<String> = ["List", "Form"]

                for parent in parents {
                    if floatingBoundary.contains(parent) {
                        return .visitChildren
                    }
                    if contentContainers.contains(parent) {
                        if let finding = context.makeFinding(rule: rule, node: node) {
                            findings.append(finding)
                        }
                        return .visitChildren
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
