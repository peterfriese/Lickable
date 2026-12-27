import LickableCore
import SwiftSyntax

public struct MacOSMissingSettingsSceneRule: LickableRule {
    public let id = "LK-MAC01"
    public let name = "macOS App scene missing native Settings scene"
    public let lickID: LickID = .macos
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .info
    public let applicability = RuleApplicability(requiredPlatform: .macos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "settings")
    public let summary = "macOS apps should expose preferences through a native `Settings { ... }` scene (wired automatically to ⌘,) rather than an iOS-style pushed settings screen."
    public let fix = "Add a `#if os(macOS) Settings { SettingsView() } #endif` scene to your `App` body."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: MacOSMissingSettingsSceneRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MacOSMissingSettingsSceneRule, context: FileContext) {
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
                if text.contains("WindowGroup") && !text.contains("Settings"),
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
