import LickableCore
import SwiftSyntax

public struct WatchOSBrightBackgroundRule: LickableRule {
    public let id = "LK-WCH01"
    public let name = "Opaque white/light background violates watchOS OLED black-ground discipline"
    public let lickID: LickID = .watchos
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(requiredPlatform: .watchos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "designing-for-watchos")
    public let summary = "Using opaque `.background(.white)` / `Color.white` on watchOS creates harsh bezel seams and drains OLED battery."
    public let fix = "Keep watchOS canvases pure black or use subtle full-bleed `.containerBackground(..., for: .navigation)` gradients."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: WatchOSBrightBackgroundRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: WatchOSBrightBackgroundRule, context: FileContext) {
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
                if text == ".white" || text == "Color.white",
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
