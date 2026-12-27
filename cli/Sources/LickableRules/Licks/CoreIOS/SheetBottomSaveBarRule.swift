import SwiftSyntax

public struct SheetBottomSaveBarRule: LickableRule {
    public let id = "LK-S08"
    public let name = "Pinned bottom bar inside modal sheet"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .sheetsAndKeyboard
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "sheets")
    public let summary = "`.safeAreaInset(edge: .bottom)` inside a `.sheet`, `.fullScreenCover`, or modal `Form` duplicates iOS's canonical sheet header and steals vertical space when the keyboard rises."
    public let fix = "Move Cancel/Save actions to the sheet's `NavigationStack` toolbar using `ToolbarItem(placement: .cancellationAction)` and `.confirmationAction`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: SheetBottomSaveBarRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: SheetBottomSaveBarRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "safeAreaInset" else {
                    return .visitChildren
                }
                // Check edge is .bottom
                guard let edgeExpr = SyntaxHelpers.argument(labeled: "edge", in: node),
                      SyntaxHelpers.containsMemberIdentifier(named: "bottom", in: edgeExpr) else {
                    return .visitChildren
                }

                // Context-aware check: only flag when inside a .sheet/.fullScreenCover or applied to a Form/sheet struct
                let inModalCall = SyntaxHelpers.isInsideCall(["sheet", "fullScreenCover", "Form"], node: node)
                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                let attachedToForm = chained.contains("Form")
                let inSheetStruct = Self.isInsideSheetNamedStruct(node: node)

                if (inModalCall || attachedToForm || inSheetStruct),
                   let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }

            private static func isInsideSheetNamedStruct(node: some SyntaxProtocol) -> Bool {
                var current: Syntax? = node.parent
                while let parent = current {
                    if let decl = parent.as(StructDeclSyntax.self) {
                        let lower = decl.name.text.lowercased()
                        if lower.contains("sheet") || lower.contains("modal") || lower.contains("editor") {
                            return true
                        }
                    }
                    current = parent.parent
                }
                return false
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}
