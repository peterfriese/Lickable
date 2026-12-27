import LickableCore
import SwiftSyntax

public struct VisionOSOpaqueWindowBackgroundRule: LickableRule {
    public let id = "LK-VIS02"
    public let name = "Opaque flat background blocks visionOS glassmorphic window material"
    public let lickID: LickID = .visionos
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(requiredPlatform: .visionos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "designing-for-visionos")
    public let summary = "Applying opaque `.background(.white)` or `.background(.black)` blocks Apple Vision Pro's adaptive glassmorphic window translucency."
    public let fix = "Use default system glass window backgrounds (`.glassBackgroundEffect()`) and semantic vibrational materials."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: VisionOSOpaqueWindowBackgroundRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: VisionOSOpaqueWindowBackgroundRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "background",
                      let firstArg = node.arguments.first?.expression else {
                    return .visitChildren
                }
                let text = firstArg.trimmedDescription
                if text == ".white" || text == "Color.white" || text == ".black" || text == "Color.black",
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
