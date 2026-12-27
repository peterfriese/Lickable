import LickableCore
import SwiftSyntax

public struct PreEnclosedGlassSymbolRule: LickableRule {
    public let id = "LK-S07"
    public let name = "Pre-enclosed SF Symbol inside toolbar or Liquid Glass control"
    public let lickID: LickID = .liquidGlass
    public let category: RuleCategory = .liquidGlass
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(minIOSVersion: SemanticVersion(major: 26, minor: 0))
    public let appleDocRef: AppleDocRef? = AppleDocRef(
        higTopic: "sf-symbols",
        xcodeDoc: "SwiftUI-Implementing-Liquid-Glass-Design.md",
        skill: "swiftui-liquid-glass"
    )
    public let summary = "Using pre-enclosed `*.circle` / `*.square` SF Symbols inside `.toolbar`, `ToolbarItem`, or `.glassEffect()` creates double-encapsulated circles."
    public let fix = "Use bare glyph symbols (e.g., `\"plus\"`, `\"xmark\"`, `\"ellipsis\"`) and let the native toolbar or Liquid Glass capsule provide the boundary."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: PreEnclosedGlassSymbolRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: PreEnclosedGlassSymbolRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard let symbolExpr = SyntaxHelpers.argument(labeled: "systemName", in: node)
                    ?? SyntaxHelpers.argument(labeled: "systemImage", in: node),
                      let symbolName = SyntaxHelpers.stringLiteralValue(of: symbolExpr) else {
                    return .visitChildren
                }

                let isPreEnclosed = symbolName.hasSuffix(".circle")
                    || symbolName.hasSuffix(".circle.fill")
                    || symbolName.hasSuffix(".square")
                    || symbolName.hasSuffix(".square.fill")
                guard isPreEnclosed else { return .visitChildren }

                // Context-aware: ONLY flag inside toolbar / ToolbarItem / ToolbarItemGroup or attached to .glassEffect / circular button
                let inToolbarOrGlass = SyntaxHelpers.isInsideCall(
                    ["toolbar", "ToolbarItem", "ToolbarItemGroup", "GlassEffectContainer"],
                    node: node
                )
                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                let hasGlassOrCircle = chained.contains("glassEffect") || chained.contains("buttonBorderShape")

                if (inToolbarOrGlass || hasGlassOrCircle),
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
