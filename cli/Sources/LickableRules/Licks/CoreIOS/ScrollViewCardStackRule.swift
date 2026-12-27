import SwiftSyntax

public struct ScrollViewCardStackRule: LickableRule {
    public let id = "LK-S17"
    public let name = "ScrollView + LazyVStack replacing native List/Form"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "lists-and-tables")
    public let summary = "A single-column `ScrollView { LazyVStack { ForEach(...) } }` loses native cell recycling, swipe actions, selection highlights, edit mode, and VoiceOver list semantics."
    public let fix = "Prefer `List(.insetGrouped)` / `List(.plain)` or `Form` for standard vertical data collections; use `LazyVGrid(columns: [GridItem(.adaptive(...))])` for genuine multi-column cards."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: ScrollViewCardStackRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: ScrollViewCardStackRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "ScrollView" else {
                    return .visitChildren
                }
                // Skip horizontal scroll views (carousels / chip strips are legitimate)
                if let firstArg = node.arguments.first?.expression,
                   SyntaxHelpers.containsMemberIdentifier(named: "horizontal", in: firstArg) {
                    return .visitChildren
                }

                guard let closure = node.trailingClosure else { return .visitChildren }
                let hasLazyVStack = SyntaxHelpers.containsDescendantCall(named: ["LazyVStack"], in: closure)
                let hasForEach = SyntaxHelpers.containsDescendantCall(named: ["ForEach"], in: closure)
                let hasGrid = SyntaxHelpers.containsDescendantCall(named: ["LazyVGrid", "Grid"], in: closure)

                if hasLazyVStack && hasForEach && !hasGrid,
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
