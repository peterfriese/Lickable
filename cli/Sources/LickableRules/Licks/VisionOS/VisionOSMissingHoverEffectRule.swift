import LickableCore
import SwiftSyntax

public struct VisionOSMissingHoverEffectRule: LickableRule {
    public let id = "LK-VIS01"
    public let name = "Custom plain button missing .hoverEffect() on visionOS"
    public let lickID: LickID = .visionos
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .error
    public let applicability = RuleApplicability(requiredPlatform: .visionos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "eyes")
    public let summary = "Custom `.buttonStyle(.plain)` controls on visionOS lack eye-tracking gaze feedback unless `.hoverEffect()` is attached."
    public let fix = "Attach `.hoverEffect()` (and `.contentShape(.hoverEffect, ...)` matching the button shape) so users get immediate gaze confirmation."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: VisionOSMissingHoverEffectRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: VisionOSMissingHoverEffectRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "buttonStyle",
                      let firstArg = node.arguments.first?.expression,
                      SyntaxHelpers.containsMemberIdentifier(named: "plain", in: firstArg) else {
                    return .visitChildren
                }
                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                if !chained.contains("hoverEffect"),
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
