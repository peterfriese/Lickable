import SwiftSyntax

public struct SideEffectInBodyRule: LickableRule {
    public let id = "LK-P08"
    public let name = "Side effect or expensive allocation inside View body"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .identityAndPerf
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(skill: "swiftui-specialist")
    public let summary = "Executing side effects (`print`, `URLSession`, `Task`, synchronous I/O, or persistence writes) or allocating expensive formatters/coders directly inside a View's `body` causes repeated per-render work."
    public let fix = "Use Swift's `.formatted(...)` `FormatStyle` APIs (or cached formatters/coders) and move side effects or async work into `.task(id:)`, `.onChange(of:)`, or action handlers."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: SideEffectInBodyRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: SideEffectInBodyRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
                let bodyAccessors = node.bindings.compactMap { binding -> AccessorBlockSyntax? in
                    guard binding.pattern.trimmedDescription == "body" else { return nil }
                    return binding.accessorBlock
                }
                guard !bodyAccessors.isEmpty else {
                    return .visitChildren
                }
                let isViewBody = isImmediatelyInsideViewOrModifier(node: node)
                    || (isImmediatelyInsideExtension(node: node) && node.bindings.contains {
                        $0.typeAnnotation?.type.trimmedDescription == "some View"
                    })
                guard isViewBody else {
                    return .visitChildren
                }

                for accessor in bodyAccessors {
                    recordSideEffects(in: accessor)
                }
                return .skipChildren
            }

            override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
                guard node.name.text == "body",
                      let bodyBlock = node.body,
                      isImmediatelyInsideViewModifier(node: node) else {
                    return .visitChildren
                }

                recordSideEffects(in: bodyBlock)
                return .skipChildren
            }

            private func recordSideEffects(in syntax: some SyntaxProtocol) {
                let finder = BodySideEffectFinder(viewMode: .sourceAccurate)
                finder.walk(syntax)
                for match in finder.matches {
                    if let finding = context.makeFinding(rule: rule, node: match) {
                        findings.append(finding)
                    }
                }
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }
}

private func enclosingTypeInheritedNames(for node: some SyntaxProtocol) -> [String]? {
    var current: Syntax? = node.parent
    while let parent = current {
        if let structDecl = parent.as(StructDeclSyntax.self) {
            return structDecl.inheritanceClause?.inheritedTypes.map { $0.type.trimmedDescription } ?? []
        }
        if let extDecl = parent.as(ExtensionDeclSyntax.self) {
            return extDecl.inheritanceClause?.inheritedTypes.map { $0.type.trimmedDescription } ?? []
        }
        if parent.is(ClassDeclSyntax.self) || parent.is(EnumDeclSyntax.self) || parent.is(ActorDeclSyntax.self) {
            return []
        }
        current = parent.parent
    }
    return nil
}

private func isImmediatelyInsideExtension(node: some SyntaxProtocol) -> Bool {
    var current: Syntax? = node.parent
    while let parent = current {
        if parent.is(ExtensionDeclSyntax.self) {
            return true
        }
        if parent.is(StructDeclSyntax.self)
            || parent.is(ClassDeclSyntax.self)
            || parent.is(EnumDeclSyntax.self)
            || parent.is(ActorDeclSyntax.self) {
            return false
        }
        current = parent.parent
    }
    return false
}

private func isImmediatelyInsideViewOrModifier(node: some SyntaxProtocol) -> Bool {
    guard let inherited = enclosingTypeInheritedNames(for: node) else { return false }
    return inherited.contains {
        $0 == "View" || $0.hasSuffix(".View") || $0 == "ViewModifier" || $0.hasSuffix(".ViewModifier")
    }
}

private func isImmediatelyInsideViewModifier(node: some SyntaxProtocol) -> Bool {
    guard let inherited = enclosingTypeInheritedNames(for: node) else { return false }
    return inherited.contains {
        $0 == "ViewModifier" || $0.hasSuffix(".ViewModifier")
    }
}

private final class BodySideEffectFinder: SyntaxVisitor {
    private static let knownModulePrefixes: Set<String> = [
        "Swift", "Foundation", "Dispatch", "SwiftUI", "_Concurrency",
    ]

    private static let expensiveAllocationTypes: Set<String> = [
        "DateFormatter",
        "NumberFormatter",
        "ISO8601DateFormatter",
        "RelativeDateTimeFormatter",
        "ByteCountFormatter",
        "MeasurementFormatter",
        "DateComponentsFormatter",
        "DateIntervalFormatter",
        "PersonNameComponentsFormatter",
        "ListFormatter",
        "JSONDecoder",
        "JSONEncoder",
        "PropertyListDecoder",
        "PropertyListEncoder",
    ]

    private static let freeSideEffectFunctions: Set<String> = [
        "print",
        "debugPrint",
        "NSLog",
        "dump",
    ]

    private static let deferredHandlerModifiers: Set<String> = [
        "task",
        "onAppear",
        "onDisappear",
        "onChange",
        "onReceive",
        "onSubmit",
        "onOpenURL",
        "onContinueUserActivity",
        "refreshable",
        "onTapGesture",
        "onLongPressGesture",
        "onDelete",
        "onMove",
        "onDrop",
        "onDrag",
        "onHover",
        "onKeyPress",
        "onPreferenceChange",
        "onGeometryChange",
        "onScrollPhaseChange",
        "onScrollVisibilityChange",
        "onScrollTargetVisibilityChange",
        "onScrollGeometryChange",
        "onEnded",
        "onChanged",
        "onAccessibilityAction",
        "accessibilityAction",
        "onExitCommand",
        "onMoveCommand",
        "onPlayPauseCommand",
        "onCommand",
        "onCopyCommand",
        "onPasteCommand",
        "onCutCommand",
        "onInsert",
    ]

    private static let callbackLabels: Set<String> = [
        "action",
        "primaryAction",
        "perform",
        "pressing",
        "set",
        "completion",
        "handler",
    ]

    private static let dispatchSchedulingMethods: Set<String> = [
        "async",
        "asyncAfter",
        "sync",
    ]

    private static let userDefaultsMutationMethods: Set<String> = [
        "set",
        "setValue",
        "removeObject",
        "synchronize",
    ]

    private static let knownSyncOrCollectionCalls: Set<String> = [
        "withAnimation",
        "withTransaction",
        "autoreleasepool",
        "withCheckedContinuation",
        "withCheckedThrowingContinuation",
        "withUnsafePointer",
        "withUnsafeMutablePointer",
        "withUnsafeBytes",
        "withUnsafeMutableBytes",
        "map",
        "compactMap",
        "flatMap",
        "filter",
        "reduce",
        "forEach",
        "sorted",
        "first",
        "contains",
        "allSatisfy",
    ]

    private static let knownViewBuilderContainers: Set<String> = [
        "VStack", "HStack", "ZStack",
        "LazyVStack", "LazyHStack", "LazyVGrid", "LazyHGrid",
        "Grid", "GridRow",
        "List", "Form", "Section", "Group", "GroupBox",
        "ScrollView", "ScrollViewReader",
        "NavigationStack", "NavigationSplitView", "NavigationView", "NavigationLink",
        "TabView", "Tab",
        "ForEach",
        "GeometryReader", "ViewThatFits", "TimelineView", "Canvas",
        "ControlGroup", "Menu", "DisclosureGroup", "LabeledContent",
        "GlassEffectContainer",
        "WindowGroup", "Settings", "DocumentGroup",
    ]

    private static let fileManagerSideEffectMethods: Set<String> = [
        "createFile",
        "removeItem",
        "copyItem",
        "moveItem",
        "createDirectory",
        "replaceItemAt",
        "contents",
        "contentsOfDirectory",
    ]

    var matches: [Syntax] = []

    override func visit(_ node: FunctionDeclSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
        .skipChildren
    }

    override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
        if isDirectURLSessionReference(node) {
            matches.append(Syntax(node))
            return .skipChildren
        }
        return .visitChildren
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if isSideEffectCall(node) {
            matches.append(Syntax(node))
            return .skipChildren
        }

        // Always inspect the receiver expression (e.g., the View hierarchy before `.onAppear { ... }`).
        walk(node.calledExpression)

        let name = SyntaxHelpers.calleeName(of: node)

        if isDeferredHandlerModifier(node, calleeName: name) {
            for arg in node.arguments where !isClosureExpression(arg.expression) {
                walk(arg.expression)
            }
            for extra in node.additionalTrailingClosures where extra.label.text == "label" {
                walk(extra.closure)
            }
            return .skipChildren
        }

        if isButtonCall(node) {
            let hasExplicitActionOrIntent = node.arguments.contains { arg in
                arg.label?.text == "action" || arg.label?.text == "intent"
            }
            for arg in node.arguments {
                if let label = arg.label?.text, isCallbackLabel(label), isClosureExpression(arg.expression) {
                    continue
                }
                walk(arg.expression)
            }
            if let trailing = node.trailingClosure, hasExplicitActionOrIntent {
                walk(trailing)
            }
            for extra in node.additionalTrailingClosures {
                if isCallbackLabel(extra.label.text) {
                    continue
                }
                walk(extra.closure)
            }
            return .skipChildren
        }

        for arg in node.arguments {
            if let label = arg.label?.text, isCallbackLabel(label), isClosureExpression(arg.expression) {
                continue
            }
            walk(arg.expression)
        }
        if let trailing = node.trailingClosure, !isLikelyActionClosure(trailing, on: node) {
            walk(trailing)
        }
        for extra in node.additionalTrailingClosures {
            if isCallbackLabel(extra.label.text) {
                continue
            }
            walk(extra.closure)
        }
        return .skipChildren
    }

    private func isLikelyActionClosure(_ closure: ClosureExprSyntax, on call: FunctionCallExprSyntax) -> Bool {
        if call.calledExpression.is(ClosureExprSyntax.self) {
            return false
        }
        if let name = SyntaxHelpers.calleeName(of: call),
           Self.knownSyncOrCollectionCalls.contains(name) {
            return false
        }
        let hasLabelClosure = call.additionalTrailingClosures.contains { $0.label.text == "label" }
            || call.arguments.contains { $0.label?.text == "label" }
        if hasLabelClosure {
            return true
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self),
           member.declName.baseName.text != "init" {
            return false
        }
        if let name = SyntaxHelpers.calleeName(of: call),
           Self.knownViewBuilderContainers.contains(name) {
            return false
        }
        if containsDiscardVariableBinding(in: closure.statements) {
            return false
        }
        return containsImperativeActionStatement(in: closure.statements)
    }

    private func containsDiscardVariableBinding(in statements: CodeBlockItemListSyntax) -> Bool {
        for item in statements {
            if let varDecl = item.item.as(VariableDeclSyntax.self),
               varDecl.bindings.contains(where: { $0.pattern.trimmedDescription == "_" }) {
                return true
            }
        }
        return false
    }

    private func containsImperativeActionStatement(in statements: CodeBlockItemListSyntax) -> Bool {
        for item in statements {
            let expr: ExprSyntax?
            if let e = item.item.as(ExprSyntax.self) {
                expr = e
            } else if let exprStmt = item.item.as(ExpressionStmtSyntax.self) {
                expr = exprStmt.expression
            } else {
                expr = nil
            }
            guard let rawExpr = expr else { continue }
            let unwrapped = unwrapImperativeWrappers(rawExpr)
            if let call = unwrapped.as(FunctionCallExprSyntax.self),
               isImperativeSideEffectCall(call) {
                return true
            }
            if let seq = unwrapped.as(SequenceExprSyntax.self),
               seq.elements.contains(where: { $0.is(AssignmentExprSyntax.self) }) {
                return true
            }
            if let infix = unwrapped.as(InfixOperatorExprSyntax.self),
               infix.operator.is(AssignmentExprSyntax.self) {
                return true
            }
            if let ifExpr = unwrapped.as(IfExprSyntax.self) {
                if containsImperativeActionStatement(in: ifExpr.body.statements) {
                    return true
                }
                if case .codeBlock(let elseBlock) = ifExpr.elseBody,
                   containsImperativeActionStatement(in: elseBlock.statements) {
                    return true
                }
            }
        }
        return false
    }

    private func unwrapImperativeWrappers(_ expr: ExprSyntax) -> ExprSyntax {
        if let tryExpr = expr.as(TryExprSyntax.self) {
            return unwrapImperativeWrappers(tryExpr.expression)
        }
        if let awaitExpr = expr.as(AwaitExprSyntax.self) {
            return unwrapImperativeWrappers(awaitExpr.expression)
        }
        return expr
    }

    private func isImperativeSideEffectCall(_ node: FunctionCallExprSyntax) -> Bool {
        let called = unwrapGenericSpecialization(node.calledExpression)
        if let directName = directTypeOrFunctionName(of: called),
           Self.expensiveAllocationTypes.contains(directName) {
            return false
        }
        return isSideEffectCall(node)
    }

    private func isSideEffectCall(_ node: FunctionCallExprSyntax) -> Bool {
        let called = unwrapGenericSpecialization(node.calledExpression)

        if let directName = directTypeOrFunctionName(of: called) {
            if Self.freeSideEffectFunctions.contains(directName) {
                return true
            }
            if Self.expensiveAllocationTypes.contains(directName) {
                return true
            }
            if directName == "URLSession" {
                return true
            }
            if directName == "Task", hasTaskOperationClosure(in: node) {
                return true
            }
            if (directName == "Data" || directName == "String"),
               (SyntaxHelpers.hasArgument(labeled: "contentsOf", in: node)
                || SyntaxHelpers.hasArgument(labeled: "contentsOfFile", in: node)) {
                return true
            }
        }

        if let member = called.as(MemberAccessExprSyntax.self),
           member.declName.baseName.text == "detached",
           let base = member.base,
           directTypeOrFunctionName(of: base) == "Task",
           hasTaskOperationClosure(in: node) {
            return true
        }

        if let root = rootReceiverName(of: called),
           let callee = SyntaxHelpers.calleeName(of: node) {
            if root == "URLSession" {
                return true
            }
            if root == "DispatchQueue", Self.dispatchSchedulingMethods.contains(callee) {
                return true
            }
            if root == "UserDefaults", Self.userDefaultsMutationMethods.contains(callee) {
                return true
            }
            if root == "NotificationCenter", callee == "post" {
                return true
            }
            if root == "FileManager", Self.fileManagerSideEffectMethods.contains(callee) {
                return true
            }
        }

        return false
    }

    private func isDirectURLSessionReference(_ node: MemberAccessExprSyntax) -> Bool {
        guard let base = node.base else { return false }
        guard directTypeOrFunctionName(of: base) == "URLSession" else { return false }
        return node.declName.baseName.text == "shared"
    }

    private func isDeferredHandlerModifier(_ node: FunctionCallExprSyntax, calleeName: String?) -> Bool {
        guard let calleeName, Self.deferredHandlerModifiers.contains(calleeName) else {
            return false
        }
        return node.calledExpression.is(MemberAccessExprSyntax.self)
    }

    private func isButtonCall(_ node: FunctionCallExprSyntax) -> Bool {
        directTypeOrFunctionName(of: unwrapGenericSpecialization(node.calledExpression)) == "Button"
    }

    private func isCallbackLabel(_ label: String) -> Bool {
        if Self.callbackLabels.contains(label) {
            return true
        }
        if label.hasPrefix("on"), label.count > 2 {
            let thirdIndex = label.index(label.startIndex, offsetBy: 2)
            return label[thirdIndex].isUppercase
        }
        return false
    }

    private func hasTaskOperationClosure(in node: FunctionCallExprSyntax) -> Bool {
        if node.trailingClosure != nil {
            return true
        }
        return node.arguments.contains { arg in
            arg.label?.text == "operation" && isClosureExpression(arg.expression)
        }
    }

    private func isClosureExpression(_ expr: ExprSyntax) -> Bool {
        if expr.is(ClosureExprSyntax.self) {
            return true
        }
        if let tuple = expr.as(TupleExprSyntax.self),
           tuple.elements.count == 1,
           let only = tuple.elements.first,
           only.label == nil {
            return isClosureExpression(only.expression)
        }
        return false
    }

    private func unwrapGenericSpecialization(_ expr: ExprSyntax) -> ExprSyntax {
        if let generic = expr.as(GenericSpecializationExprSyntax.self) {
            return generic.expression
        }
        return expr
    }

    private func directTypeOrFunctionName(of expr: ExprSyntax) -> String? {
        let unwrapped = unwrapGenericSpecialization(expr)
        if let decl = unwrapped.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text
        }
        if let member = unwrapped.as(MemberAccessExprSyntax.self),
           let base = member.base {
            let memberName = member.declName.baseName.text
            if memberName == "init" {
                return directTypeOrFunctionName(of: base)
            }
            if let baseDecl = base.as(DeclReferenceExprSyntax.self),
               Self.knownModulePrefixes.contains(baseDecl.baseName.text) {
                return memberName
            }
        }
        return nil
    }

    private func rootReceiverName(of expr: ExprSyntax) -> String? {
        if let opt = expr.as(OptionalChainingExprSyntax.self) {
            return rootReceiverName(of: opt.expression)
        }
        if let force = expr.as(ForceUnwrapExprSyntax.self) {
            return rootReceiverName(of: force.expression)
        }
        if let tryExpr = expr.as(TryExprSyntax.self) {
            return rootReceiverName(of: tryExpr.expression)
        }
        if let awaitExpr = expr.as(AwaitExprSyntax.self) {
            return rootReceiverName(of: awaitExpr.expression)
        }
        if let generic = expr.as(GenericSpecializationExprSyntax.self) {
            return rootReceiverName(of: generic.expression)
        }
        if let call = expr.as(FunctionCallExprSyntax.self) {
            return rootReceiverName(of: call.calledExpression)
        }
        if let member = expr.as(MemberAccessExprSyntax.self) {
            guard let base = member.base else { return nil }
            if let baseDecl = base.as(DeclReferenceExprSyntax.self),
               Self.knownModulePrefixes.contains(baseDecl.baseName.text) {
                return member.declName.baseName.text
            }
            return rootReceiverName(of: base)
        }
        if let decl = expr.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text
        }
        return nil
    }
}
