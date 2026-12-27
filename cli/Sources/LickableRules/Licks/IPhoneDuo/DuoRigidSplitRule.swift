import SwiftSyntax

public struct DuoRigidSplitRule: LickableRule {
    public let id = "LK-D02"
    public let name = "Rigid side-by-side HStack split without adaptive reflow"
    public let lickID: LickID = .iphoneDuo
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(requiresIPhoneDuo: true)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "split-views", skill: "swiftui-iphone-duo")
    public let summary = "Side-by-side `HStack` splits (such as two `ScrollView`/`List` columns or a fixed-width sidebar paired with a content pane) crush content when iPhone Duo folds to its compact cover display."
    public let fix = "Use `NavigationSplitView`, `ArrangementView`, or `AnyLayout` (`HStackLayout` ↔ `VStackLayout`) so columns adapt smoothly across fold/unfold."

    private static let scrollablePaneCalls: Set<String> = [
        "ScrollView", "List", "Form", "Table", "NavigationStack",
    ]

    private static let layoutContainerCalls: Set<String> = [
        "VStack", "ZStack", "LazyVStack", "LazyVGrid", "Grid",
        "TabView", "Group", "NavigationSplitView",
    ]

    private static let separatorCalls: Set<String> = [
        "Divider", "Spacer",
    ]

    private static let nonPanePrimitives: Set<String> = [
        "Image", "AsyncImage", "Color", "Rectangle", "RoundedRectangle",
        "Circle", "Capsule", "Ellipse", "Divider", "Spacer", "ProgressView",
        "Toggle", "Slider", "Stepper", "Picker", "Label",
    ]

    private static let nonContentLeafViews: Set<String> = [
        "Text", "Button", "Link", "ShareLink", "Menu", "EditButton",
        "RenameButton", "PasteButton", "SignInWithAppleButton",
        "ContentUnavailableView", "EmptyView", "TextField", "SecureField",
    ]

    private static let exemptControlAncestors: Set<String> = [
        "ViewThatFits", "Button", "NavigationLink", "Menu", "Label",
        "Toggle", "Picker", "ToolbarItem", "ToolbarItemGroup",
        "GlassEffectContainer",
    ]

    private static let rowContainerAncestors: Set<String> = [
        "List", "Form", "Table",
    ]

    private static let modalOrDecoratorModifiers: Set<String> = [
        "sheet", "fullScreenCover", "popover", "inspector", "overlay",
        "background", "confirmationDialog", "alert", "contextMenu",
        "safeAreaInset",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: DuoRigidSplitRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: DuoRigidSplitRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "HStack",
                      let closure = DuoRigidSplitRule.stackContentClosure(of: node) else {
                    return .visitChildren
                }

                if DuoRigidSplitRule.isExemptHStack(node) {
                    return .visitChildren
                }

                let numericConstants = DuoRigidSplitRule.visibleNumericConstants(around: node)
                let panes = DuoRigidSplitRule.collectPanes(
                    from: closure.statements,
                    numericConstants: numericConstants
                )
                guard panes.count >= 2 else {
                    return .visitChildren
                }

                let scrollableCount = panes.filter(\.isScrollablePane).count
                var isRigidSplit = scrollableCount >= 2

                if !isRigidSplit && !DuoRigidSplitRule.isInsideRowContainer(node) {
                    // Fixed-width sidebar/inspector pane paired with a sibling content pane.
                    let hasWideRigidPane = panes.enumerated().contains { index, pane in
                        guard let width = pane.rigidWidth, width >= 180 else { return false }
                        return panes.enumerated().contains { otherIndex, other in
                            otherIndex != index && other.isContentPane
                        }
                    }

                    // Two or more fixed-width columns whose combined rigid width overflows a compact screen.
                    let rigidColumns = panes.compactMap { pane -> Double? in
                        guard let width = pane.rigidWidth, width >= 140 else { return nil }
                        return width
                    }
                    let overflowsCompactWidth = rigidColumns.count >= 2
                        && rigidColumns.reduce(0, +) >= 320

                    isRigidSplit = hasWideRigidPane || overflowsCompactWidth
                }

                if isRigidSplit, let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }

    private struct PaneInfo {
        let isScrollablePane: Bool
        let rigidWidth: Double?
        let isContentPane: Bool
    }

    private enum WidthGuardKind {
        case regularOnly
        case compactOnly
    }

    private static func stackContentClosure(of call: FunctionCallExprSyntax) -> ClosureExprSyntax? {
        if let trailing = call.trailingClosure {
            return trailing
        }
        if let contentArg = SyntaxHelpers.argument(labeled: "content", in: call) {
            return contentArg.as(ClosureExprSyntax.self)
        }
        return nil
    }

    private static func isExemptHStack(_ node: FunctionCallExprSyntax) -> Bool {
        var child: Syntax = Syntax(node)
        while let parent = child.parent {
            if let call = parent.as(FunctionCallExprSyntax.self),
               call.calledExpression.id != child.id,
               let name = SyntaxHelpers.calleeName(of: call) {
                if exemptControlAncestors.contains(name) {
                    return true
                }
                if name == "ScrollView",
                   call.arguments.contains(where: {
                       SyntaxHelpers.containsMemberIdentifier(named: "horizontal", in: $0.expression)
                   }) {
                    return true
                }
            }

            if let ifExpr = parent.as(IfExprSyntax.self) {
                let inThen = ifExpr.body.id == child.id
                let inElse = ifExpr.elseBody?.id == child.id
                if let guardKind = classifyWidthGuard(ifExpr.conditions) {
                    if (guardKind == .regularOnly && inThen) || (guardKind == .compactOnly && inElse) {
                        return true
                    }
                }
            }

            if let switchCase = parent.as(SwitchCaseSyntax.self),
               case .case(let caseLabel) = switchCase.label {
                let items = caseLabel.caseItems
                let hasRegular = items.contains {
                    SyntaxHelpers.containsMemberIdentifier(named: "regular", in: $0.pattern)
                }
                let hasCompact = items.contains {
                    SyntaxHelpers.containsMemberIdentifier(named: "compact", in: $0.pattern)
                }
                if hasRegular && !hasCompact {
                    return true
                }
            }

            child = parent
        }
        return false
    }

    private static func isInsideRowContainer(_ node: FunctionCallExprSyntax) -> Bool {
        SyntaxHelpers.isInsideCall(rowContainerAncestors, node: node)
    }

    private static func collectPanes(
        from statements: CodeBlockItemListSyntax,
        numericConstants: [String: Double]
    ) -> [PaneInfo] {
        var panes: [PaneInfo] = []
        for item in statements {
            guard case .expr(let expr) = item.item else { continue }
            collectPanes(from: expr, numericConstants: numericConstants, into: &panes)
        }
        return panes
    }

    private static func collectPanes(
        from expr: ExprSyntax,
        numericConstants: [String: Double],
        into panes: inout [PaneInfo]
    ) {
        if let ifExpr = expr.as(IfExprSyntax.self) {
            if let guardKind = classifyWidthGuard(ifExpr.conditions) {
                switch guardKind {
                case .regularOnly:
                    // Only the else branch renders on compact displays.
                    if let elseBody = ifExpr.elseBody {
                        collectPanes(fromElseBody: elseBody, numericConstants: numericConstants, into: &panes)
                    }
                case .compactOnly:
                    // Only the then branch renders on compact displays.
                    panes.append(contentsOf: collectPanes(
                        from: ifExpr.body.statements,
                        numericConstants: numericConstants
                    ))
                }
            } else {
                // Non-size-class condition (e.g. feature/sidebar toggle) can be active on compact.
                panes.append(contentsOf: collectPanes(
                    from: ifExpr.body.statements,
                    numericConstants: numericConstants
                ))
            }
            return
        }

        let (rootExpr, modifiers) = unwrapModifierChain(expr)
        let rootCall = rootExpr.as(FunctionCallExprSyntax.self)
        let rootCallName = rootCall.flatMap { SyntaxHelpers.calleeName(of: $0) }

        // Unwrap transparent Group containers without modifiers.
        if rootCallName == "Group", modifiers.isEmpty,
           let groupCall = rootCall,
           let groupClosure = stackContentClosure(of: groupCall) {
            panes.append(contentsOf: collectPanes(
                from: groupClosure.statements,
                numericConstants: numericConstants
            ))
            return
        }

        if let name = rootCallName, separatorCalls.contains(name) {
            return
        }

        let isScrollable = containsScrollablePane(in: rootExpr)
        let (rigidWidth, expandsToFillWidth) = analyzeFrameModifiers(
            modifiers,
            rootCallName: rootCallName,
            numericConstants: numericConstants
        )

        let isContentPane: Bool
        if isScrollable || expandsToFillWidth || (rigidWidth ?? 0) >= 140 {
            isContentPane = true
        } else if let name = rootCallName {
            if layoutContainerCalls.contains(name) {
                isContentPane = true
            } else if nonPanePrimitives.contains(name) || nonContentLeafViews.contains(name) {
                isContentPane = false
            } else if let first = name.first, first.isUppercase {
                // Custom View struct (e.g. DetailView(), ArticlePane()).
                isContentPane = true
            } else {
                // Helper view-building method (e.g. detailView(), self.contentPane()).
                isContentPane = true
            }
        } else if rootExpr.is(DeclReferenceExprSyntax.self) {
            // Computed view property (e.g. detailPane).
            isContentPane = true
        } else if let member = rootExpr.as(MemberAccessExprSyntax.self),
                  member.base?.trimmedDescription == "self" {
            isContentPane = true
        } else {
            isContentPane = false
        }

        panes.append(PaneInfo(
            isScrollablePane: isScrollable,
            rigidWidth: rigidWidth,
            isContentPane: isContentPane
        ))
    }

    private static func collectPanes(
        fromElseBody elseBody: IfExprSyntax.ElseBody,
        numericConstants: [String: Double],
        into panes: inout [PaneInfo]
    ) {
        switch elseBody {
        case .codeBlock(let block):
            panes.append(contentsOf: collectPanes(
                from: block.statements,
                numericConstants: numericConstants
            ))
        case .ifExpr(let nestedIf):
            collectPanes(from: ExprSyntax(nestedIf), numericConstants: numericConstants, into: &panes)
        }
    }

    private static func unwrapModifierChain(_ expr: ExprSyntax) -> (ExprSyntax, [FunctionCallExprSyntax]) {
        var current = expr
        var modifiers: [FunctionCallExprSyntax] = []

        while let call = current.as(FunctionCallExprSyntax.self),
              let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              let base = member.base {
            let baseText = base.trimmedDescription
            if baseText == "self" || baseText == "Self" {
                break
            }
            let name = member.declName.baseName.text
            guard let first = name.first, first.isLowercase else {
                break
            }
            modifiers.append(call)
            current = base
        }

        return (current, modifiers)
    }

    private static func analyzeFrameModifiers(
        _ modifiers: [FunctionCallExprSyntax],
        rootCallName: String?,
        numericConstants: [String: Double]
    ) -> (rigidWidth: Double?, expandsToFillWidth: Bool) {
        let isNonPanePrimitive = rootCallName.map { nonPanePrimitives.contains($0) } ?? false
        var maxRigidWidth: Double?
        var expandsToFillWidth = false

        for call in modifiers where SyntaxHelpers.calleeName(of: call) == "frame" {
            if let maxWidthArg = SyntaxHelpers.argument(labeled: "maxWidth", in: call),
               SyntaxHelpers.containsMemberIdentifier(named: "infinity", in: maxWidthArg) {
                expandsToFillWidth = true
            }

            if isNonPanePrimitive {
                continue
            }

            // A small fixed height (<= 160pt) indicates a compact row control, banner, or card thumbnail,
            // rather than a full-height vertical sidebar/inspector panel.
            if let heightArg = SyntaxHelpers.argument(labeled: "height", in: call),
               let height = resolveNumericValue(of: heightArg, constants: numericConstants),
               height <= 160 {
                continue
            }

            let fixedWidth = SyntaxHelpers.argument(labeled: "width", in: call)
                .flatMap { resolveNumericValue(of: $0, constants: numericConstants) }
            let minWidth = SyntaxHelpers.argument(labeled: "minWidth", in: call)
                .flatMap { resolveNumericValue(of: $0, constants: numericConstants) }

            let candidate = [fixedWidth, minWidth].compactMap { $0 }.max()
            if let candidate, candidate > 0 {
                maxRigidWidth = max(maxRigidWidth ?? 0, candidate)
            }
        }

        return (maxRigidWidth, expandsToFillWidth)
    }

    private static func containsScrollablePane(in rootExpr: ExprSyntax) -> Bool {
        final class ScrollableFinder: SyntaxVisitor {
            var found = false

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if found { return .skipChildren }
                guard let name = SyntaxHelpers.calleeName(of: node) else {
                    return .visitChildren
                }
                if DuoRigidSplitRule.modalOrDecoratorModifiers.contains(name) {
                    // Still inspect the base view if this is a chained modifier,
                    // but do not enter modal/overlay/background closures.
                    if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                       let base = member.base {
                        walk(base)
                    }
                    return .skipChildren
                }
                if DuoRigidSplitRule.scrollablePaneCalls.contains(name) {
                    if name == "ScrollView",
                       node.arguments.contains(where: {
                           SyntaxHelpers.containsMemberIdentifier(named: "horizontal", in: $0.expression)
                       }) {
                        return .visitChildren
                    }
                    found = true
                    return .skipChildren
                }
                return .visitChildren
            }
        }

        let finder = ScrollableFinder(viewMode: .sourceAccurate)
        finder.walk(rootExpr)
        return finder.found
    }

    private static func classifyWidthGuard(_ conditions: ConditionElementListSyntax) -> WidthGuardKind? {
        for element in conditions {
            guard case .expression(let expr) = element.condition else { continue }
            if let kind = classifyWidthGuardExpr(expr) {
                return kind
            }
        }
        return nil
    }

    private static func classifyWidthGuardExpr(_ expr: ExprSyntax) -> WidthGuardKind? {
        if let tuple = expr.as(TupleExprSyntax.self), tuple.elements.count == 1,
           let inner = tuple.elements.first?.expression {
            return classifyWidthGuardExpr(inner)
        }

        if let infix = expr.as(InfixOperatorExprSyntax.self) {
            return classifyBinaryComparison(
                lhs: infix.leftOperand,
                op: infix.operator.trimmedDescription,
                rhs: infix.rightOperand
            )
        }

        if let sequence = expr.as(SequenceExprSyntax.self) {
            let elements = Array(sequence.elements)
            var index = 0
            while index + 2 < elements.count {
                if let op = elements[index + 1].as(BinaryOperatorExprSyntax.self) {
                    if let kind = classifyBinaryComparison(
                        lhs: elements[index],
                        op: op.operator.text,
                        rhs: elements[index + 2]
                    ) {
                        return kind
                    }
                }
                index += 2
            }
        }

        return nil
    }

    private static func classifyBinaryComparison(
        lhs: ExprSyntax,
        op: String,
        rhs: ExprSyntax
    ) -> WidthGuardKind? {
        if op == "==" || op == "!=" {
            let mentionsRegular = SyntaxHelpers.containsMemberIdentifier(named: "regular", in: lhs)
                || SyntaxHelpers.containsMemberIdentifier(named: "regular", in: rhs)
            let mentionsCompact = SyntaxHelpers.containsMemberIdentifier(named: "compact", in: lhs)
                || SyntaxHelpers.containsMemberIdentifier(named: "compact", in: rhs)

            if mentionsRegular && !mentionsCompact {
                return op == "==" ? .regularOnly : .compactOnly
            }
            if mentionsCompact && !mentionsRegular {
                return op == "==" ? .compactOnly : .regularOnly
            }
        }

        let lhsIsWidth = referencesWidth(lhs)
        let rhsIsWidth = referencesWidth(rhs)
        if lhsIsWidth != rhsIsWidth {
            switch (lhsIsWidth, op) {
            case (true, ">"), (true, ">="), (false, "<"), (false, "<="):
                return .regularOnly
            case (true, "<"), (true, "<="), (false, ">"), (false, ">="):
                return .compactOnly
            default:
                break
            }
        }

        return nil
    }

    private static func referencesWidth(_ expr: ExprSyntax) -> Bool {
        if let member = expr.as(MemberAccessExprSyntax.self) {
            let name = member.declName.baseName.text.lowercased()
            return name == "width" || name.hasSuffix("width")
        }
        if let decl = expr.as(DeclReferenceExprSyntax.self) {
            let name = decl.baseName.text.lowercased()
            return name == "width" || name.hasSuffix("width")
        }
        return false
    }

    private static func visibleNumericConstants(around node: some SyntaxProtocol) -> [String: Double] {
        var constants: [String: Double] = [:]
        var current: Syntax? = node.parent
        while let parent = current {
            if let statements = parent.as(CodeBlockItemListSyntax.self) {
                for item in statements {
                    guard case .decl(let decl) = item.item,
                          let varDecl = decl.as(VariableDeclSyntax.self) else { continue }
                    recordNumericBindings(from: varDecl, into: &constants)
                }
            } else if let structDecl = parent.as(StructDeclSyntax.self) {
                for member in structDecl.memberBlock.members {
                    guard let varDecl = member.decl.as(VariableDeclSyntax.self) else { continue }
                    recordNumericBindings(from: varDecl, into: &constants)
                }
            }
            current = parent.parent
        }
        return constants
    }

    private static func recordNumericBindings(
        from varDecl: VariableDeclSyntax,
        into constants: inout [String: Double]
    ) {
        for binding in varDecl.bindings {
            guard let ident = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text,
                  constants[ident] == nil,
                  let initializer = binding.initializer?.value,
                  let value = SyntaxHelpers.integerOrDoubleValue(of: initializer) else {
                continue
            }
            constants[ident] = value
        }
    }

    private static func resolveNumericValue(
        of expr: ExprSyntax,
        constants: [String: Double]
    ) -> Double? {
        if let direct = SyntaxHelpers.integerOrDoubleValue(of: expr) {
            return direct
        }
        if let decl = expr.as(DeclReferenceExprSyntax.self) {
            return constants[decl.baseName.text]
        }
        if let member = expr.as(MemberAccessExprSyntax.self),
           member.base?.trimmedDescription == "self" {
            return constants[member.declName.baseName.text]
        }
        return nil
    }
}
