import SwiftSyntax

public struct LegacyUIKitHapticsRule: LickableRule {
    public let id = "LK-S09"
    public let name = "Legacy UIKit haptic feedback generator"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .controls
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "playing-haptics")
    public let summary = "Imperative UIKit feedback generators bypass SwiftUI's declarative lifecycle and multi-platform haptics."
    public let fix = "Migrate to declarative SwiftUI `.sensoryFeedback(..., trigger:)`."

    private static let legacyGenerators: Set<String> = [
        "UIImpactFeedbackGenerator",
        "UINotificationFeedbackGenerator",
        "UISelectionFeedbackGenerator",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: LegacyUIKitHapticsRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: LegacyUIKitHapticsRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
                if LegacyUIKitHapticsRule.legacyGenerators.contains(node.baseName.text),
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
