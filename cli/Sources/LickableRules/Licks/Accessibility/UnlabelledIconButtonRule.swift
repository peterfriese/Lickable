import SwiftSyntax

public struct UnlabelledIconButtonRule: LickableRule {
    public let id = "LK-X01"
    public let name = "Icon-only Button missing Label or .accessibilityLabel"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "accessibility")
    public let summary = "An icon-only `Button` (`Button { ... } label: { Image(...) }` or `Button(action: ...) { Image(...) }`) reads raw SF Symbol names or vague labels to VoiceOver."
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
                guard UnlabelledIconButtonRule.isButtonCall(node),
                      let labelClosure = UnlabelledIconButtonRule.extractLabelClosure(from: node) else {
                    return .visitChildren
                }

                let hasImage = SyntaxHelpers.containsDescendantCall(named: ["Image"], in: labelClosure)
                let hasTextOrLabel = SyntaxHelpers.containsDescendantCall(named: ["Text", "Label"], in: labelClosure)
                guard hasImage && !hasTextOrLabel else { return .visitChildren }

                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                let hasAXLabelInClosure = SyntaxHelpers.containsDescendantCall(named: ["accessibilityLabel"], in: labelClosure)
                let hasAXLabelOnButton = chained.contains("accessibilityLabel")
                    || chained.contains("accessibilityHidden")
                    || chained.contains("accessibilityRepresentation")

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

    private static func isButtonCall(_ node: FunctionCallExprSyntax) -> Bool {
        if let decl = node.calledExpression.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text == "Button"
        }
        if let member = node.calledExpression.as(MemberAccessExprSyntax.self) {
            let name = member.declName.baseName.text
            let base = member.base?.trimmedDescription
            if name == "Button" {
                return base == nil || base == "SwiftUI"
            }
            if name == "init" {
                return base == "Button" || base == "SwiftUI.Button"
            }
            return false
        }
        if let generic = node.calledExpression.as(GenericSpecializationExprSyntax.self) {
            if let decl = generic.expression.as(DeclReferenceExprSyntax.self) {
                return decl.baseName.text == "Button"
            }
            if let member = generic.expression.as(MemberAccessExprSyntax.self) {
                let base = member.base?.trimmedDescription
                return member.declName.baseName.text == "Button"
                    && (base == nil || base == "SwiftUI")
            }
        }
        return false
    }

    private static func extractLabelClosure(from node: FunctionCallExprSyntax) -> ClosureExprSyntax? {
        if let extra = node.additionalTrailingClosures.first(where: { $0.label.text == "label" }) {
            return extra.closure
        }
        if let arg = SyntaxHelpers.argument(labeled: "label", in: node)?.as(ClosureExprSyntax.self) {
            return arg
        }
        if let trailing = node.trailingClosure,
           node.additionalTrailingClosures.isEmpty {
            let hasUnlabeledArg = node.arguments.contains { $0.label == nil }
            let hasActionOrIntentArg = node.arguments.contains {
                $0.label?.text == "action" || $0.label?.text == "intent"
            }
            if !hasUnlabeledArg && hasActionOrIntentArg {
                return trailing
            }
        }
        return nil
    }
}
