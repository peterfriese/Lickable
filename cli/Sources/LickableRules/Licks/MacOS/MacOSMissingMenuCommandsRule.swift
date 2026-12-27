import LickableCore
import SwiftSyntax

public struct MacOSMissingMenuCommandsRule: LickableRule {
    public let id = "LK-MAC03"
    public let name = "macOS WindowGroup missing menu bar .commands integration"
    public let lickID: LickID = .macos
    public let category: RuleCategory = .controls
    public let defaultSeverity: RuleSeverity = .info
    public let applicability = RuleApplicability(requiredPlatform: .macos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "the-menu-bar")
    public let summary = "macOS apps should wire domain actions and keyboard shortcuts into the menu bar via `.commands { ... }` on their primary scene."
    public let fix = "Attach `.commands { CommandGroup(...) { ... } }` to `WindowGroup` with standard macOS shortcuts."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: MacOSMissingMenuCommandsRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MacOSMissingMenuCommandsRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                let isApp = node.inheritanceClause?.inheritedTypes.contains {
                    let t = $0.type.trimmedDescription
                    return t == "App" || t.hasSuffix(".App")
                } ?? false
                guard isApp else { return .visitChildren }

                let text = node.trimmedDescription
                if text.contains("WindowGroup") && !text.contains(".commands"),
                   let finding = context.makeFinding(rule: rule, node: node.name) {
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
