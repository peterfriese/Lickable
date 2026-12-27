import SwiftSyntax

public struct InlineObservedObjectRule: LickableRule {
    public let id = "LK-P07"
    public let name = "Inline initialization of @ObservedObject property"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "Initializing an object directly on `@ObservedObject var vm = ViewModel()` recreates and drops state on every parent re-render."
    public let fix = "Own the model with `@State` (using `@Observable`) or `@StateObject`, or inject it via init without a default inline initializer."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: InlineObservedObjectRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: InlineObservedObjectRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
                let hasObservedObject = node.attributes.contains { attr in
                    attr.trimmedDescription.contains("@ObservedObject")
                }
                guard hasObservedObject else { return .visitChildren }
                let hasInitializer = node.bindings.contains { $0.initializer != nil }
                if hasInitializer, let finding = context.makeFinding(rule: rule, node: node) {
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
