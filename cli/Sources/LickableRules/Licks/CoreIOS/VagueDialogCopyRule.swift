import Foundation
import SwiftSyntax

public struct VagueDialogCopyRule: LickableRule {
    public let id = "LK-M01"
    public let name = "Vague non-verb button label inside alert or dialog"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .sheetsAndKeyboard
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "writing")
    public let summary = "Non-cancel alert/dialog buttons labeled \"OK\", \"Yes\", \"Confirm\", \"Submit\", or \"Proceed\" force users to re-read the message to know what will happen."
    public let fix = "Use a specific verb describing the action (e.g., \"Save Changes\", \"Send Invite\", \"Delete Draft\")."

    private static let alwaysVagueLabels: Set<String> = [
        "yes", "submit", "proceed", "accept", "confirm",
    ]
    private static let confirmationOKLabels: Set<String> = [
        "ok", "okay",
    ]
    private static let dialogCalleeNames: Set<String> = [
        "alert", "confirmationDialog",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: VagueDialogCopyRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: VagueDialogCopyRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Button",
                      let dialog = VagueDialogCopyRule.enclosingDialog(for: node),
                      let literal = VagueDialogCopyRule.buttonLabel(of: node) else {
                    return .visitChildren
                }

                let roleExpr = SyntaxHelpers.argument(labeled: "role", in: node)
                let isCancelRole = roleExpr.map {
                    SyntaxHelpers.containsMemberIdentifier(named: "cancel", in: $0)
                } ?? false
                if isCancelRole {
                    return .visitChildren
                }
                let isDestructiveRole = roleExpr.map {
                    SyntaxHelpers.containsMemberIdentifier(named: "destructive", in: $0)
                } ?? false

                let normalized = VagueDialogCopyRule.normalizeLabel(literal)
                let isVague: Bool
                if VagueDialogCopyRule.alwaysVagueLabels.contains(normalized) {
                    isVague = true
                } else if VagueDialogCopyRule.confirmationOKLabels.contains(normalized) {
                    isVague = VagueDialogCopyRule.isVagueOK(
                        in: dialog.call,
                        dialogKind: dialog.kind,
                        isDestructiveRole: isDestructiveRole
                    )
                } else {
                    isVague = false
                }

                if isVague, let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }

    private static func normalizeLabel(_ raw: String) -> String {
        var trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while let last = trimmed.last, last == "." || last == "!" {
            trimmed.removeLast()
        }
        return trimmed.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private static func enclosingDialog(
        for node: FunctionCallExprSyntax
    ) -> (call: FunctionCallExprSyntax, kind: String)? {
        var child: Syntax = Syntax(node)
        while let parent = child.parent {
            if let call = parent.as(FunctionCallExprSyntax.self),
               call.calledExpression.id != child.id,
               let name = SyntaxHelpers.calleeName(of: call),
               dialogCalleeNames.contains(name) {
                if isInsideMessageClause(child: child, of: call) {
                    return nil
                }
                return (call, name)
            }
            child = parent
        }
        return nil
    }

    private static func isInsideMessageClause(
        child: Syntax,
        of dialogCall: FunctionCallExprSyntax
    ) -> Bool {
        if let messageArg = dialogCall.arguments.first(where: { $0.label?.text == "message" }),
           child.id == Syntax(messageArg).id || isDescendant(child, of: Syntax(messageArg)) {
            return true
        }
        if let messageTrailing = dialogCall.additionalTrailingClosures.first(where: { $0.label.text == "message" }),
           child.id == Syntax(messageTrailing).id || isDescendant(child, of: Syntax(messageTrailing)) {
            return true
        }
        if SyntaxHelpers.hasArgument(labeled: "actions", in: dialogCall),
           let trailing = dialogCall.trailingClosure,
           child.id == Syntax(trailing).id || isDescendant(child, of: Syntax(trailing)) {
            return true
        }
        return false
    }

    private static func isDescendant(_ node: Syntax, of ancestor: Syntax) -> Bool {
        var current = node.parent
        while let parent = current {
            if parent.id == ancestor.id {
                return true
            }
            current = parent.parent
        }
        return false
    }

    private static func isVagueOK(
        in dialogCall: FunctionCallExprSyntax,
        dialogKind: String,
        isDestructiveRole: Bool
    ) -> Bool {
        if dialogKind == "confirmationDialog" || isDestructiveRole {
            return true
        }
        if let actions = actionsSyntax(of: dialogCall),
           SyntaxHelpers.countDescendantCalls(named: "Button", in: actions) > 1 {
            return true
        }
        if let title = dialogTitle(of: dialogCall),
           title.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("?") {
            return true
        }
        return false
    }

    private static func actionsSyntax(of dialogCall: FunctionCallExprSyntax) -> Syntax? {
        if let actionsArg = SyntaxHelpers.argument(labeled: "actions", in: dialogCall) {
            return Syntax(actionsArg)
        }
        if let trailing = dialogCall.trailingClosure {
            return Syntax(trailing)
        }
        return nil
    }

    private static func dialogTitle(of dialogCall: FunctionCallExprSyntax) -> String? {
        guard let firstArg = dialogCall.arguments.first else { return nil }
        if let label = firstArg.label?.text, label != "title", label != "titleKey" {
            return nil
        }
        return extractStringLiteral(from: firstArg.expression)
    }

    private static func buttonLabel(of node: FunctionCallExprSyntax) -> String? {
        if let firstArg = node.arguments.first, firstArg.label == nil {
            if let literal = extractStringLiteral(from: firstArg.expression) {
                return literal
            }
        }

        let labelSyntax: Syntax?
        if let labeledArg = SyntaxHelpers.argument(labeled: "label", in: node) {
            labelSyntax = Syntax(labeledArg)
        } else if let trailingLabel = node.additionalTrailingClosures.first(where: { $0.label.text == "label" }) {
            labelSyntax = Syntax(trailingLabel.closure)
        } else if SyntaxHelpers.hasArgument(labeled: "action", in: node),
                  let trailing = node.trailingClosure {
            labelSyntax = Syntax(trailing)
        } else {
            labelSyntax = nil
        }

        guard let labelSyntax else { return nil }
        return singleTextLiteral(in: labelSyntax)
    }

    private static func extractStringLiteral(from expr: ExprSyntax) -> String? {
        if let literal = SyntaxHelpers.stringLiteralValue(of: expr) {
            return literal
        }
        if let call = expr.as(FunctionCallExprSyntax.self),
           let callee = SyntaxHelpers.calleeName(of: call),
           callee == "Text" || callee == "LocalizedStringKey" || callee == "String",
           let firstArg = call.arguments.first,
           firstArg.label == nil {
            return SyntaxHelpers.stringLiteralValue(of: firstArg.expression)
        }
        return nil
    }

    private static func singleTextLiteral(in syntax: Syntax) -> String? {
        final class LabelCollector: SyntaxVisitor {
            var textNodeCount = 0
            var literals: [String] = []

            init() {
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard let callee = SyntaxHelpers.calleeName(of: node) else {
                    return .visitChildren
                }
                if callee == "Button" {
                    return .skipChildren
                }
                if callee == "Text" || callee == "Label" {
                    textNodeCount += 1
                    if let firstArg = node.arguments.first,
                       firstArg.label == nil,
                       let literal = VagueDialogCopyRule.extractStringLiteral(from: firstArg.expression) {
                        literals.append(literal)
                    }
                    return .skipChildren
                }
                return .visitChildren
            }
        }

        let collector = LabelCollector()
        collector.walk(syntax)
        guard collector.textNodeCount == 1, collector.literals.count == 1 else {
            return nil
        }
        return collector.literals[0]
    }
}
