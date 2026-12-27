import LickableCore
import SwiftSyntax

public struct VisionOSMissingHoverEffectRule: LickableRule {
    public let id = "LK-VIS01"
    public let name = "Interactive control missing .hoverEffect() on visionOS"
    public let lickID: LickID = .visionos
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .error
    public let applicability = RuleApplicability(requiredPlatform: .visionos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "eyes")
    public let summary = "Plain/unstyled buttons and custom interactive controls on visionOS lack eye-tracking gaze feedback unless `.hoverEffect()` is attached."
    public let fix = "Attach `.hoverEffect()` (and `.contentShape(.hoverEffect, ...)` matching the control shape) or use a bordered/glass button style so users get immediate gaze confirmation."

    private static let plainButtonStyleNames: Set<String> = [
        "plain",
        "PlainButtonStyle",
        "borderless",
        "BorderlessButtonStyle",
    ]

    private static let systemInteractiveContainers: Set<String> = [
        "List",
        "Form",
        "Menu",
        "ToolbarItem",
        "ToolbarItemGroup",
        "toolbar",
        "ornament",
        "CommandGroup",
        "CommandMenu",
        "alert",
        "confirmationDialog",
        "contextMenu",
        "swipeActions",
        "ControlGroup",
        "Picker",
        "Table",
        "NavigationLink",
    ]

    private static let swiftUIViewProtocols: Set<String> = [
        "View",
        "ViewModifier",
        "Scene",
        "ToolbarContent",
        "Commands",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: VisionOSMissingHoverEffectRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: VisionOSMissingHoverEffectRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard let callee = SyntaxHelpers.calleeName(of: node) else {
                    return .visitChildren
                }

                if callee == "buttonStyle" {
                    checkButtonStyleCall(node)
                } else if VisionOSMissingHoverEffectRule.isButtonCall(node) {
                    checkButtonCall(node)
                } else if callee == "onTapGesture" {
                    checkTapGestureCall(node)
                }

                return .visitChildren
            }

            private func checkButtonStyleCall(_ node: FunctionCallExprSyntax) {
                guard !VisionOSMissingHoverEffectRule.isExcludedFromVisionOS(node: node),
                      let firstArg = node.arguments.first?.expression,
                      VisionOSMissingHoverEffectRule.isPlainOrBorderlessStyle(firstArg) else {
                    return
                }

                let chain = VisionOSMissingHoverEffectRule.modifierChain(around: node)
                if VisionOSMissingHoverEffectRule.chainHasGazeFeedback(chain.modifiers) {
                    return
                }

                if let root = chain.root {
                    if let rootCall = root.as(FunctionCallExprSyntax.self),
                       VisionOSMissingHoverEffectRule.isButtonCall(rootCall) {
                        if let labelClosure = VisionOSMissingHoverEffectRule.extractLabelClosure(from: rootCall),
                           VisionOSMissingHoverEffectRule.subtreeHasGazeFeedback(labelClosure) {
                            return
                        }
                    } else if VisionOSMissingHoverEffectRule.containerButtonsAllHaveGazeFeedback(in: root) {
                        return
                    }
                }

                if VisionOSMissingHoverEffectRule.hasAncestorHoverEffect(node: node) {
                    return
                }

                if let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
            }

            private func checkButtonCall(_ node: FunctionCallExprSyntax) {
                guard VisionOSMissingHoverEffectRule.isInsideSwiftUIViewContext(node: node),
                      !VisionOSMissingHoverEffectRule.isExcludedFromVisionOS(node: node) else {
                    return
                }

                let chain = VisionOSMissingHoverEffectRule.modifierChain(around: node)
                if VisionOSMissingHoverEffectRule.chainHasGazeFeedback(chain.modifiers) {
                    return
                }

                // If this Button has an explicit .buttonStyle(...) on its chain:
                // - styled (e.g. .bordered, .borderedProminent, .glass) is exempt;
                // - plain/borderless is reported on the .buttonStyle(...) call to avoid duplicates.
                if chain.modifiers.contains(where: { SyntaxHelpers.calleeName(of: $0) == "buttonStyle" }) {
                    return
                }

                if let labelClosure = VisionOSMissingHoverEffectRule.extractLabelClosure(from: node),
                   VisionOSMissingHoverEffectRule.subtreeHasGazeFeedback(labelClosure) {
                    return
                }

                if VisionOSMissingHoverEffectRule.isHandledByAncestorContext(buttonNode: node) {
                    return
                }

                if let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
            }

            private func checkTapGestureCall(_ node: FunctionCallExprSyntax) {
                guard VisionOSMissingHoverEffectRule.isInsideSwiftUIViewContext(node: node),
                      !VisionOSMissingHoverEffectRule.isExcludedFromVisionOS(node: node) else {
                    return
                }

                // Exempt multi-tap gestures (e.g. double-tap to zoom).
                if let countExpr = SyntaxHelpers.argument(labeled: "count", in: node),
                   let count = SyntaxHelpers.integerOrDoubleValue(of: countExpr),
                   count > 1 {
                    return
                }

                let chain = VisionOSMissingHoverEffectRule.modifierChain(around: node)
                if VisionOSMissingHoverEffectRule.chainHasGazeFeedback(chain.modifiers) {
                    return
                }

                if let root = chain.root {
                    if let rootCall = root.as(FunctionCallExprSyntax.self),
                       VisionOSMissingHoverEffectRule.isButtonCall(rootCall)
                        || SyntaxHelpers.calleeName(of: rootCall) == "NavigationLink" {
                        return
                    }
                    if VisionOSMissingHoverEffectRule.subtreeHasGazeFeedback(root) {
                        return
                    }
                }

                if VisionOSMissingHoverEffectRule.hasAncestorHoverEffect(node: node)
                    || SyntaxHelpers.isInsideCall(["Button", "List", "Form", "NavigationLink"], node: node) {
                    return
                }

                if let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }

    // MARK: - Modifier Chain Helpers

    private struct ModifierChain {
        let root: ExprSyntax?
        let modifiers: [FunctionCallExprSyntax]
    }

    private static func modifierChain(around node: FunctionCallExprSyntax) -> ModifierChain {
        var downward: [FunctionCallExprSyntax] = []
        var root: ExprSyntax?

        // Walk downward through fluent modifier base expressions.
        var cursor = node
        while true {
            if isButtonCall(cursor) {
                root = ExprSyntax(cursor)
                break
            }
            if let member = cursor.calledExpression.as(MemberAccessExprSyntax.self),
               let rawBase = member.base {
                let base = unwrapParentheses(rawBase)
                if let baseCall = base.as(FunctionCallExprSyntax.self) {
                    downward.append(cursor)
                    cursor = baseCall
                    continue
                } else {
                    downward.append(cursor)
                    root = base
                    break
                }
            } else {
                root = ExprSyntax(cursor)
                break
            }
        }

        // Walk upward through outer fluent modifiers attached to `node`.
        var upward: [FunctionCallExprSyntax] = []
        var current: ExprSyntax = ExprSyntax(node)
        while true {
            current = wrapIfSingleTupleElement(current)
            if let member = current.parent?.as(MemberAccessExprSyntax.self),
               member.base?.id == current.id,
               let parentCall = member.parent?.as(FunctionCallExprSyntax.self),
               parentCall.calledExpression.id == member.id {
                upward.append(parentCall)
                current = ExprSyntax(parentCall)
            } else {
                break
            }
        }

        return ModifierChain(root: root, modifiers: downward.reversed() + upward)
    }

    private static func unwrapParentheses(_ expr: ExprSyntax) -> ExprSyntax {
        var current = expr
        while let tuple = current.as(TupleExprSyntax.self),
              tuple.elements.count == 1,
              let first = tuple.elements.first,
              first.label == nil {
            current = first.expression
        }
        return current
    }

    private static func wrapIfSingleTupleElement(_ expr: ExprSyntax) -> ExprSyntax {
        var current = expr
        while let labeled = current.parent?.as(LabeledExprSyntax.self),
              labeled.label == nil,
              let list = labeled.parent?.as(LabeledExprListSyntax.self),
              list.count == 1,
              let tuple = list.parent?.as(TupleExprSyntax.self) {
            current = ExprSyntax(tuple)
        }
        return current
    }

    // MARK: - Gaze Feedback & Button Style Classification

    private static func isPlainOrBorderlessStyle(_ expr: ExprSyntax) -> Bool {
        plainButtonStyleNames.contains {
            SyntaxHelpers.containsMemberIdentifier(named: $0, in: expr)
        }
    }

    private static func isValidHoverEffectCall(_ call: FunctionCallExprSyntax) -> Bool {
        guard let name = SyntaxHelpers.calleeName(of: call) else { return false }
        guard name == "hoverEffect" || name == "glassEffect" else { return false }
        if let enabledArg = SyntaxHelpers.argument(labeled: "isEnabled", in: call),
           enabledArg.trimmedDescription == "false" {
            return false
        }
        return true
    }

    private static func chainHasGazeFeedback(_ modifiers: [FunctionCallExprSyntax]) -> Bool {
        modifiers.contains(where: isValidHoverEffectCall)
    }

    private static func subtreeHasGazeFeedback(_ node: some SyntaxProtocol) -> Bool {
        let finder = HoverEffectSubtreeFinder()
        finder.walk(node)
        return finder.found
    }

    private static func containerButtonsAllHaveGazeFeedback(in container: ExprSyntax) -> Bool {
        let collector = VisionButtonCollector()
        collector.walk(container)
        guard !collector.buttons.isEmpty else { return false }

        return collector.buttons.allSatisfy { button in
            let chain = modifierChain(around: button)
            if chainHasGazeFeedback(chain.modifiers) {
                return true
            }
            if let styleCall = chain.modifiers.first(where: { SyntaxHelpers.calleeName(of: $0) == "buttonStyle" }),
               let arg = styleCall.arguments.first?.expression,
               !isPlainOrBorderlessStyle(arg) {
                return true
            }
            if let labelClosure = extractLabelClosure(from: button),
               subtreeHasGazeFeedback(labelClosure) {
                return true
            }
            return false
        }
    }

    // MARK: - Ancestor Context Checks

    private static func isHandledByAncestorContext(buttonNode: FunctionCallExprSyntax) -> Bool {
        var child: Syntax = Syntax(buttonNode)
        while let parent = child.parent {
            if let call = parent.as(FunctionCallExprSyntax.self),
               call.calledExpression.id != child.id {
                if let name = SyntaxHelpers.calleeName(of: call),
                   systemInteractiveContainers.contains(name) {
                    return true
                }
                let ancestorChain = modifierChain(around: call)
                if chainHasGazeFeedback(ancestorChain.modifiers) {
                    return true
                }
                // Any enclosing .buttonStyle(...) either supplies a styled system button
                // (exempt) or is a plain/borderless style already reported on the modifier.
                if ancestorChain.modifiers.contains(where: { SyntaxHelpers.calleeName(of: $0) == "buttonStyle" }) {
                    return true
                }
            }
            child = parent
        }
        return false
    }

    private static func hasAncestorHoverEffect(node: some SyntaxProtocol) -> Bool {
        var child: Syntax = Syntax(node)
        while let parent = child.parent {
            if let call = parent.as(FunctionCallExprSyntax.self),
               call.calledExpression.id != child.id {
                let ancestorChain = modifierChain(around: call)
                if chainHasGazeFeedback(ancestorChain.modifiers) {
                    return true
                }
            }
            child = parent
        }
        return false
    }

    // MARK: - Button & SwiftUI Context Recognition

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

    private static func isInsideSwiftUIViewContext(node: some SyntaxProtocol) -> Bool {
        var current: Syntax? = node.parent
        while let parent = current {
            if let fn = parent.as(FunctionDeclSyntax.self) {
                if hasViewBuilderAttribute(fn.attributes) || returnsSwiftUISomeProtocol(fn.signature.returnClause?.type) {
                    return true
                }
            } else if let variable = parent.as(VariableDeclSyntax.self) {
                if hasViewBuilderAttribute(variable.attributes) {
                    return true
                }
                for binding in variable.bindings {
                    if returnsSwiftUISomeProtocol(binding.typeAnnotation?.type) {
                        return true
                    }
                }
            } else if let structDecl = parent.as(StructDeclSyntax.self) {
                let inherited = structDecl.inheritanceClause?.inheritedTypes.map {
                    $0.type.trimmedDescription
                } ?? []
                if inherited.contains(where: { typeName in
                    swiftUIViewProtocols.contains(typeName)
                        || swiftUIViewProtocols.contains(where: { typeName.hasSuffix(".\($0)") })
                }) {
                    return true
                }
                return false
            } else if parent.is(ClassDeclSyntax.self)
                        || parent.is(EnumDeclSyntax.self)
                        || parent.is(ActorDeclSyntax.self) {
                return false
            }
            current = parent.parent
        }
        return false
    }

    private static func hasViewBuilderAttribute(_ attributes: AttributeListSyntax) -> Bool {
        attributes.contains { element in
            guard let attr = element.as(AttributeSyntax.self) else { return false }
            let name = attr.attributeName.trimmedDescription
            return name == "ViewBuilder" || name.hasSuffix(".ViewBuilder")
        }
    }

    private static func returnsSwiftUISomeProtocol(_ type: TypeSyntax?) -> Bool {
        guard let text = type?.trimmedDescription else { return false }
        return swiftUIViewProtocols.contains { proto in
            text == "some \(proto)" || text == "some SwiftUI.\(proto)"
        }
    }

    // MARK: - Platform Compiler Condition Guard (#if)

    private static func isExcludedFromVisionOS(node: some SyntaxProtocol) -> Bool {
        var current: Syntax? = node.parent
        while let parent = current {
            if let clause = parent.as(IfConfigClauseSyntax.self) {
                if let condition = clause.condition,
                   evaluateVisionOSCondition(condition) == false {
                    return true
                }
                if let ifConfig = clause.parent?.parent?.as(IfConfigDeclSyntax.self) {
                    for prior in ifConfig.clauses {
                        if prior.id == clause.id { break }
                        if let priorCond = prior.condition,
                           evaluateVisionOSCondition(priorCond) == true {
                            return true
                        }
                    }
                }
            }
            current = parent.parent
        }
        return false
    }

    /// Tri-state evaluator for `#if` conditions on visionOS:
    /// - `true`: explicitly targets visionOS
    /// - `false`: explicitly excludes visionOS
    /// - `nil`: platform-agnostic / unknown
    private static func evaluateVisionOSCondition(_ expr: ExprSyntax) -> Bool? {
        let unwrapped = unwrapParentheses(expr)

        if let prefix = unwrapped.as(PrefixOperatorExprSyntax.self),
           prefix.operator.text == "!" {
            guard let inner = evaluateVisionOSCondition(prefix.expression) else { return nil }
            return !inner
        }

        if let infix = unwrapped.as(InfixOperatorExprSyntax.self) {
            let op = infix.operator.trimmedDescription
            let lhs = evaluateVisionOSCondition(infix.leftOperand)
            let rhs = evaluateVisionOSCondition(infix.rightOperand)
            if op == "&&" {
                return triAnd(lhs, rhs)
            }
            if op == "||" {
                return triOr(lhs, rhs)
            }
            return nil
        }

        if let seq = unwrapped.as(SequenceExprSyntax.self) {
            var orGroups: [[ExprSyntax]] = [[]]
            for elem in seq.elements {
                if let binOp = elem.as(BinaryOperatorExprSyntax.self) {
                    if binOp.operator.text == "||" {
                        orGroups.append([])
                    } else if binOp.operator.text == "&&" {
                        continue
                    } else {
                        return nil
                    }
                } else {
                    orGroups[orGroups.count - 1].append(elem)
                }
            }

            var overall: Bool? = false
            for group in orGroups {
                guard !group.isEmpty else { return nil }
                var groupVal: Bool? = true
                for item in group {
                    groupVal = triAnd(groupVal, evaluateVisionOSCondition(item))
                }
                overall = triOr(overall, groupVal)
            }
            return overall
        }

        if let call = unwrapped.as(FunctionCallExprSyntax.self),
           let name = SyntaxHelpers.calleeName(of: call),
           let arg = call.arguments.first?.expression.trimmedDescription {
            if name == "os" {
                if arg == "visionOS" { return true }
                if ["iOS", "macOS", "watchOS", "tvOS", "Linux", "Windows", "Android"].contains(arg) {
                    return false
                }
            } else if name == "canImport" {
                if ["AppKit", "WatchKit"].contains(arg) {
                    return false
                }
            }
        }

        return nil
    }

    private static func triAnd(_ lhs: Bool?, _ rhs: Bool?) -> Bool? {
        if lhs == false || rhs == false { return false }
        if lhs == true && rhs == true { return true }
        return nil
    }

    private static func triOr(_ lhs: Bool?, _ rhs: Bool?) -> Bool? {
        if lhs == true || rhs == true { return true }
        if lhs == false && rhs == false { return false }
        return nil
    }

    fileprivate static func isValidHoverEffectCallForVisitor(_ call: FunctionCallExprSyntax) -> Bool {
        isValidHoverEffectCall(call)
    }

    fileprivate static func isButtonCallForVisitor(_ call: FunctionCallExprSyntax) -> Bool {
        isButtonCall(call)
    }
}

private final class HoverEffectSubtreeFinder: SyntaxVisitor {
    var found = false

    init() {
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if found { return .skipChildren }
        if VisionOSMissingHoverEffectRule.isValidHoverEffectCallForVisitor(node) {
            found = true
            return .skipChildren
        }
        return .visitChildren
    }
}

private final class VisionButtonCollector: SyntaxVisitor {
    var buttons: [FunctionCallExprSyntax] = []

    init() {
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if VisionOSMissingHoverEffectRule.isButtonCallForVisitor(node) {
            buttons.append(node)
        }
        return .visitChildren
    }
}
