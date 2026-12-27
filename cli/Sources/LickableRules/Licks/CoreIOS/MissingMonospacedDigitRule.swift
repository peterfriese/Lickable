import SwiftSyntax

public struct MissingMonospacedDigitRule: LickableRule {
    public let id = "LK-T02"
    public let name = "Live timer Text missing .monospacedDigit()"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "typography")
    public let summary = "Live countdown/timer `Text(timerInterval:)` or `Text(..., style: .timer)` without `.monospacedDigit()` causes horizontal jitter on every tick."
    public let fix = "Attach `.monospacedDigit()` (and `.contentTransition(.numericText())` where animated) so digits align cleanly without shifting neighbors."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: MissingMonospacedDigitRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MissingMonospacedDigitRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Text" else {
                    return .visitChildren
                }

                let isTimerInterval = SyntaxHelpers.hasArgument(labeled: "timerInterval", in: node)
                let isTimerStyle: Bool = {
                    guard let styleExpr = SyntaxHelpers.argument(labeled: "style", in: node) else { return false }
                    return SyntaxHelpers.containsMemberIdentifier(named: "timer", in: styleExpr)
                        || SyntaxHelpers.containsMemberIdentifier(named: "relative", in: styleExpr)
                }()

                guard isTimerInterval || isTimerStyle else {
                    return .visitChildren
                }

                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                if !chained.contains("monospacedDigit") && !chained.contains("monospaced"),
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
