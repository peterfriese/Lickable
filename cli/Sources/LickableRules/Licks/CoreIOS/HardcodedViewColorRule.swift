import SwiftSyntax

public struct HardcodedViewColorRule: LickableRule {
    public let id = "LK-S12"
    public let name = "Hardcoded hex/RGB color in SwiftUI view modifier"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "color")
    public let summary = "Hardcoded hex or RGB `Color` literals inside SwiftUI surface modifiers do not adapt across Light, Dark, Elevated Dark, and Increased Contrast."
    public let fix = "Use semantic system colors (`Color(.systemBackground)`, `.primary`, `.tint`) or Asset Catalog color sets tuned for Light/Dark/High Contrast."

    private static let surfaceModifiers: Set<String> = [
        "background",
        "foregroundStyle",
        "foregroundColor",
        "tint",
        "listRowBackground",
        "fill",
        "stroke",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: HardcodedViewColorRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: HardcodedViewColorRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Color" else {
                    return .visitChildren
                }

                let hasHexOrRGB = SyntaxHelpers.hasArgument(labeled: "hex", in: node)
                    || SyntaxHelpers.hasArgument(labeled: "red", in: node)
                    || SyntaxHelpers.hasArgument(labeled: "hue", in: node)
                guard hasHexOrRGB else { return .visitChildren }

                // Scope strictly to SwiftUI View surface modifiers (eliminates color utility / parser false positives)
                let inSurfaceModifier = SyntaxHelpers.isInsideCall(HardcodedViewColorRule.surfaceModifiers, node: node)
                let inView = SyntaxHelpers.isInsideViewStruct(node: node)

                if inSurfaceModifier && inView,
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
