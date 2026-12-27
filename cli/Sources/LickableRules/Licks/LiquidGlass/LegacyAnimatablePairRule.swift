import LickableCore
import SwiftSyntax

public struct LegacyAnimatablePairRule: LickableRule {
    public let id = "LK-S10"
    public let name = "Legacy AnimatablePair boilerplate on iOS 26+"
    public let lickID: LickID = .liquidGlass
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(minIOSVersion: SemanticVersion(major: 26, minor: 0))
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "Manual `AnimatablePair` chains are superseded by SwiftUI's `@Animatable` macro on iOS 26+ targets."
    public let fix = "Adopt `@Animatable` (with `@AnimatableIgnored` on non-interpolated properties) instead of hand-writing `AnimatablePair`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: LegacyAnimatablePairRule
            let context: FileContext
            var findings: [Finding] = []
            var reportedLines: Set<Int> = []

            init(rule: LegacyAnimatablePairRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
                if node.name.text == "AnimatablePair" {
                    report(node)
                }
                return .visitChildren
            }

            override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
                if node.baseName.text == "AnimatablePair" {
                    report(node)
                }
                return .visitChildren
            }

            private func report(_ node: some SyntaxProtocol) {
                let line = context.location(of: node).line
                if !reportedLines.contains(line), let finding = context.makeFinding(rule: rule, node: node) {
                    reportedLines.insert(line)
                    findings.append(finding)
                }
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
