import SwiftSyntax

public struct Sub44ptHitTargetRule: LickableRule {
    public let id = "LK-X02"
    public let name = "Sub-44pt explicit frame on interactive control"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "accessibility")
    public let summary = "Setting an explicit width or height under 44pt directly on a `Button` or `Toggle` violates Apple's 44×44pt minimum touch target guideline."
    public let fix = "Ensure interactive controls maintain at least `.frame(minWidth: 44, minHeight: 44)` with `.contentShape(Rectangle())`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: Sub44ptHitTargetRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: Sub44ptHitTargetRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "frame" else {
                    return .visitChildren
                }

                // Check if directly attached to a Button / Toggle expression
                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                guard chained.contains("Button") || chained.contains("Toggle") else {
                    return .visitChildren
                }

                let widthVal = SyntaxHelpers.argument(labeled: "width", in: node)
                    .flatMap { SyntaxHelpers.integerOrDoubleValue(of: $0) }
                let heightVal = SyntaxHelpers.argument(labeled: "height", in: node)
                    .flatMap { SyntaxHelpers.integerOrDoubleValue(of: $0) }

                let tooSmallWidth = widthVal.map { $0 > 0 && $0 < 44 } ?? false
                let tooSmallHeight = heightVal.map { $0 > 0 && $0 < 44 } ?? false

                if (tooSmallWidth || tooSmallHeight),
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
