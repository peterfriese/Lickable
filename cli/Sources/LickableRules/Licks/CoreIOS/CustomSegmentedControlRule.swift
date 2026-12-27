import SwiftSyntax

public struct CustomSegmentedControlRule: LickableRule {
    public let id = "LK-S14"
    public let name = "Custom matchedGeometryEffect control"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .controls
    public let defaultSeverity: RuleSeverity = .info
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "segmented-controls")
    public let summary = "`.matchedGeometryEffect` on a `Capsule` / `RoundedRectangle` often rebuilds a native `Picker(.segmented)` or `TabView` without native drag-scrubbing or accessibility traits."
    public let fix = "Verify this is a documented Signature Moment; for standard tab/filter switches prefer `Picker(...).pickerStyle(.segmented)`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: CustomSegmentedControlRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: CustomSegmentedControlRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "matchedGeometryEffect" else {
                    return .visitChildren
                }
                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                let isPillShape = chained.contains("Capsule") || chained.contains("RoundedRectangle")
                    || SyntaxHelpers.isInsideCall(["HStack", "ForEach"], node: node)
                if isPillShape, let finding = context.makeFinding(rule: rule, node: node) {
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
