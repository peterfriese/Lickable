import SwiftSyntax

public struct LegacyDeviceBranchingRule: LickableRule {
    public let id = "LK-S03"
    public let name = "Legacy shared-state device/screen branching"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "app-resizability")
    public let summary = "Reading `UIScreen.main`, `UIDevice.current.(userInterfaceIdiom|orientation)`, or `interfaceOrientation` breaks continuous window resizability."
    public let fix = "Use `@Environment(\\.horizontalSizeClass)`, `@Environment(\\.displayScale)`, `AnyLayout`, `ViewThatFits`, or container geometry (`onGeometryChange`)."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: LegacyDeviceBranchingRule
            let context: FileContext
            var findings: [Finding] = []
            var reportedLines: Set<Int> = []

            init(rule: LegacyDeviceBranchingRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
                let memberName = node.declName.baseName.text
                let baseText = node.base?.trimmedDescription ?? ""

                let isMatch: Bool
                if baseText == "UIScreen" && memberName == "main" {
                    isMatch = true
                } else if baseText.contains("UIDevice.current") &&
                    (memberName == "userInterfaceIdiom" || memberName == "orientation") {
                    isMatch = true
                } else if memberName == "statusBarOrientation" || memberName == "interfaceOrientation" {
                    isMatch = true
                } else {
                    isMatch = false
                }

                if isMatch {
                    let line = context.location(of: node).line
                    if !reportedLines.contains(line), let finding = context.makeFinding(rule: rule, node: node) {
                        reportedLines.insert(line)
                        findings.append(finding)
                    }
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
