import LickableCore
import SwiftSyntax

public struct MissingGlassContainerRule: LickableRule {
    public let id = "LK-G03"
    public let name = "Adjacent floating glass controls missing GlassEffectContainer"
    public let lickID: LickID = .liquidGlass
    public let category: RuleCategory = .liquidGlass
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(minIOSVersion: SemanticVersion(major: 26, minor: 0))
    public let appleDocRef: AppleDocRef? = AppleDocRef(
        higTopic: "materials",
        xcodeDoc: "SwiftUI-Implementing-Liquid-Glass-Design.md",
        skill: "swiftui-liquid-glass"
    )
    public let summary = "Multiple sibling `.glassEffect(...)` controls in an `HStack`/`VStack` without a shared `GlassEffectContainer` sample inconsistently and cannot morph together."
    public let fix = "Wrap sibling floating glass controls inside `GlassEffectContainer(spacing: ...)`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: MissingGlassContainerRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MissingGlassContainerRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard let name = SyntaxHelpers.calleeName(of: node),
                      (name == "HStack" || name == "VStack"),
                      let closure = node.trailingClosure else {
                    return .visitChildren
                }
                if SyntaxHelpers.isInsideCall(["GlassEffectContainer"], node: node) {
                    return .visitChildren
                }
                if SyntaxHelpers.containsDescendantCall(named: ["GlassEffectContainer"], in: closure) {
                    return .visitChildren
                }

                let glassCount = SyntaxHelpers.countDescendantCalls(named: "glassEffect", in: closure)
                if glassCount >= 2, let finding = context.makeFinding(rule: rule, node: node) {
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
