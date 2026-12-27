import SwiftSyntax

public struct UnlabelledIconButtonRule: LickableRule {
    public let id = "LK-X01"
    public let name = "Icon-only Button missing Label or .accessibilityLabel"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "accessibility")
    public let summary = "An icon-only `Button { ... } label: { Image(systemName: ...) }` reads raw SF Symbol names or vague labels to VoiceOver."
    public let fix = "Use `Button(\"Add\", systemImage: \"plus\") { ... }`, `Label(\"Add\", systemImage: \"plus\")`, or attach `.accessibilityLabel(\"...\")`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: UnlabelledIconButtonRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: UnlabelledIconButtonRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Button" else {
                    return .visitChildren
                }
                // Find label closure: either `label: { ... }` additional trailing closure or argument
                let labelClosure: ClosureExprSyntax? = {
                    if let extra = node.additionalTrailingClosures.first(where: { $0.label.text == "label" }) {
                        return extra.closure
                    }
                    if let arg = SyntaxHelpers.argument(labeled: "label", in: node)?.as(ClosureExprSyntax.self) {
                        return arg
                    }
                    return nil
                }()
                guard let labelClosure else { return .visitChildren }

                let hasImage = SyntaxHelpers.containsDescendantCall(named: ["Image"], in: labelClosure)
                let hasTextOrLabel = SyntaxHelpers.containsDescendantCall(named: ["Text", "Label"], in: labelClosure)
                guard hasImage && !hasTextOrLabel else { return .visitChildren }

                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                let hasAXLabelInClosure = SyntaxHelpers.containsDescendantCall(named: ["accessibilityLabel"], in: labelClosure)
                let hasAXLabelOnButton = chained.contains("accessibilityLabel") || chained.contains("accessibilityHidden")

                if !hasAXLabelInClosure && !hasAXLabelOnButton,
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
