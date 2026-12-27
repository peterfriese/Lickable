import SwiftSyntax

public struct ManualListDividerRule: LickableRule {
    public let id = "LK-S18"
    public let name = "Manual Divider() inside List"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "lists-and-tables")
    public let summary = "`List` already draws native inset separators; adding manual `Divider()` views creates doubled hairlines and uneven spacing."
    public let fix = "Remove manual `Divider()` inside `List` and use `Section` grouping or `.listRowSeparator(...)`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: ManualListDividerRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: ManualListDividerRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Divider" else {
                    return .visitChildren
                }
                let parents = SyntaxHelpers.enclosingCallNames(for: node)
                // Direct inside List or Section inside List (not inside an overlay/popover/sheet inside a list)
                if let listIndex = parents.firstIndex(of: "List") {
                    let intervening = Set(parents[..<listIndex])
                    let escapesList = !intervening.isDisjoint(with: ["sheet", "popover", "fullScreenCover", "overlay", "VStack"])
                    if !escapesList, let finding = context.makeFinding(rule: rule, node: node) {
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
