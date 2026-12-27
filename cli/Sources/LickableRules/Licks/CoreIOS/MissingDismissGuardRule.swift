import SwiftSyntax

public struct MissingDismissGuardRule: LickableRule {
    public let id = "LK-K01"
    public let name = "Modal editor sheet missing interactiveDismissDisabled"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .sheetsAndKeyboard
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "sheets")
    public let summary = "Editable modal sheets with text inputs should guard dirty state with `.interactiveDismissDisabled(hasUnsavedChanges)` so accidental swipe-downs do not discard user work."
    public let fix = "Track `hasUnsavedChanges`, attach `.interactiveDismissDisabled(hasUnsavedChanges)`, and confirm discard on Cancel when dirty."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: MissingDismissGuardRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MissingDismissGuardRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                let isView = node.inheritanceClause?.inheritedTypes.contains {
                    let t = $0.type.trimmedDescription
                    return t == "View" || t.hasSuffix(".View")
                } ?? false
                guard isView else { return .visitChildren }

                let lowerName = node.name.text.lowercased()
                let looksLikeEditorSheet = lowerName.contains("sheet")
                    || lowerName.contains("editor")
                    || lowerName.contains("compose")
                    || lowerName.contains("add")
                    || lowerName.contains("edit")
                guard looksLikeEditorSheet else { return .visitChildren }

                let source = node.trimmedDescription
                let hasEditableField = SyntaxHelpers.containsDescendantCall(
                    named: ["TextField", "TextEditor", "SecureField"],
                    in: node
                )
                let hasState = source.contains("@State")
                let hasDismissGuard = SyntaxHelpers.containsDescendantCall(
                    named: ["interactiveDismissDisabled"],
                    in: node
                )

                if hasEditableField && hasState && !hasDismissGuard,
                   let finding = context.makeFinding(rule: rule, node: node.name) {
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
