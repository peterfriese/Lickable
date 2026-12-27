import LickableCore
import SwiftSyntax

public struct StackedGlassMaterialRule: LickableRule {
    public let id = "LK-G02"
    public let name = "Stacked .glassEffect() with legacy blur material"
    public let lickID: LickID = .liquidGlass
    public let category: RuleCategory = .liquidGlass
    public let defaultSeverity: RuleSeverity = .error
    public let applicability = RuleApplicability(minIOSVersion: SemanticVersion(major: 26, minor: 0))
    public let appleDocRef: AppleDocRef? = AppleDocRef(
        higTopic: "materials",
        xcodeDoc: "SwiftUI-Implementing-Liquid-Glass-Design.md",
        skill: "swiftui-liquid-glass"
    )
    public let summary = "Stacking `.glassEffect()` with `.ultraThinMaterial`/`.thinMaterial`/`.regularMaterial` causes muddy double refraction and frame drops."
    public let fix = "Remove the manual material background and let `.glassEffect(...)` handle the optical surface on its own."

    private static let blurMaterials = [
        ".ultraThinMaterial",
        ".thinMaterial",
        ".regularMaterial",
        ".thickMaterial",
        ".ultraThickMaterial",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: StackedGlassMaterialRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: StackedGlassMaterialRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "glassEffect" else {
                    return .visitChildren
                }
                // Walk up to the outermost fluent modifier chain of this view
                var top: Syntax = Syntax(node)
                while let parent = top.parent {
                    if parent.is(MemberAccessExprSyntax.self) || parent.is(FunctionCallExprSyntax.self) {
                        top = parent
                    } else {
                        break
                    }
                }
                let chainText = top.trimmedDescription
                if StackedGlassMaterialRule.blurMaterials.contains(where: { chainText.contains($0) }),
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
