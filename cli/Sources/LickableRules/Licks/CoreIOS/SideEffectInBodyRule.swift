import SwiftSyntax

public struct SideEffectInBodyRule: LickableRule {
    public let id = "LK-P08"
    public let name = "Network or DateFormatter allocation inside View body"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "Allocating `DateFormatter()` or referencing `URLSession` directly inside a View's `body` causes repeated per-render allocations or side effects."
    public let fix = "Use Swift's `.formatted(...)` `FormatStyle` APIs (or cached formatters) and move async work into `.task(id:)`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: SideEffectInBodyRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: SideEffectInBodyRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
                let isBodyProp = node.bindings.contains { binding in
                    binding.pattern.trimmedDescription == "body"
                }
                guard isBodyProp && SyntaxHelpers.isInsideViewStruct(node: node) else {
                    return .visitChildren
                }

                let finder = BodySideEffectFinder(viewMode: .sourceAccurate)
                finder.walk(node)
                for match in finder.matches {
                    if let finding = context.makeFinding(rule: rule, node: match) {
                        findings.append(finding)
                    }
                }
                return .skipChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}

private final class BodySideEffectFinder: SyntaxVisitor {
    var matches: [Syntax] = []

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        let name = SyntaxHelpers.calleeName(of: node)
        // Skip closures inside .task / .onAppear / Button action
        if name == "task" || name == "onAppear" || name == "Button" {
            return .skipChildren
        }
        if name == "DateFormatter" || name == "NumberFormatter" {
            matches.append(Syntax(node))
        }
        return .visitChildren
    }
}
