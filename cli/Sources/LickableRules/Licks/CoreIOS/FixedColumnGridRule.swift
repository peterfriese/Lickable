import SwiftSyntax

public struct FixedColumnGridRule: LickableRule {
    public let id = "LK-A01"
    public let name = "Fixed-column LazyVGrid instead of adaptive GridItem"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "app-resizability")
    public let summary = "Hardcoding a fixed column count in `LazyVGrid` prevents smooth reflow across compact iPhone, landscape, iPad Split View, and AX Dynamic Type."
    public let fix = "Replace fixed `Array(repeating: GridItem(.flexible()), count: N)` or repeated `GridItem(.fixed(...))` columns with `[GridItem(.adaptive(minimum: 160))]`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: FixedColumnGridRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: FixedColumnGridRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "LazyVGrid",
                      let columnsExpr = SyntaxHelpers.argument(labeled: "columns", in: node) else {
                    return .visitChildren
                }
                let text = columnsExpr.trimmedDescription
                if text.contains(".adaptive(") {
                    return .visitChildren
                }
                let hasRepeating = text.contains("Array(repeating:") && text.contains("GridItem")
                let hasMultipleFixedOrFlexible: Bool = {
                    guard let arr = columnsExpr.as(ArrayExprSyntax.self) else { return false }
                    return arr.elements.count >= 2 && text.contains("GridItem")
                }()

                if (hasRepeating || hasMultipleFixedOrFlexible),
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
