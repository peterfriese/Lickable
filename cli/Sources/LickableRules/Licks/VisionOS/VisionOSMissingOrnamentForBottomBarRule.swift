import LickableCore
import SwiftSyntax

public struct VisionOSMissingOrnamentForBottomBarRule: LickableRule {
    public let id = "LK-VIS03"
    public let name = "Bottom safeAreaInset toolbar on visionOS instead of spatial .ornament"
    public let lickID: LickID = .visionos
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .info
    public let applicability = RuleApplicability(requiredPlatform: .visionos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "ornaments")
    public let summary = "On visionOS, persistent bottom control bars belong in a floating spatial `.ornament(attachmentAnchor: .scene(.bottom))` rather than crowding the main window via `.safeAreaInset(edge: .bottom)`."
    public let fix = "Move persistent bottom controls into `.ornament(attachmentAnchor: .scene(.bottom)) { ... }` on visionOS."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: VisionOSMissingOrnamentForBottomBarRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: VisionOSMissingOrnamentForBottomBarRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "safeAreaInset",
                      let edgeExpr = SyntaxHelpers.argument(labeled: "edge", in: node),
                      SyntaxHelpers.containsMemberIdentifier(named: "bottom", in: edgeExpr),
                      let finding = context.makeFinding(rule: rule, node: node) else {
                    return .visitChildren
                }
                findings.append(finding)
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
