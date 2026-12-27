import SwiftSyntax

public struct SheetFormWithoutNavStackRule: LickableRule {
    public let id = "LK-K03"
    public let name = "Sheet Form missing enclosing NavigationStack"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .sheetsAndKeyboard
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "sheets")
    public let summary = "Presenting a `Form` inside `.sheet` without an enclosing `NavigationStack` prevents canonical top-bar `.cancellationAction` / `.confirmationAction` placement."
    public let fix = "Wrap the sheet's `Form` inside a `NavigationStack` with `.navigationTitle(...)` and top-bar Cancel/Save `ToolbarItem`s."

    private static let presentedModalModifiers: Set<String> = [
        "sheet",
        "fullScreenCover",
    ]

    private static let nestedPresentationModifiers: Set<String> = [
        "sheet",
        "fullScreenCover",
        "popover",
        "inspector",
    ]

    private static let navigationContainers: Set<String> = [
        "NavigationStack",
        "NavigationSplitView",
    ]

    private static let navigationHostModifiers: Set<String> = [
        "navigationDestination",
    ]

    private static let sheetPresentationModifiers: Set<String> = [
        "presentationDetents",
        "presentationDragIndicator",
        "presentationCornerRadius",
        "presentationBackground",
        "presentationBackgroundInteraction",
        "presentationContentInteraction",
        "interactiveDismissDisabled",
    ]

    private static let nonModalSheetPrefixes: Set<String> = [
        "answer", "baking", "balance", "bed", "call", "character", "cheat",
        "contact", "cookie", "cover", "cut", "data", "fact", "ice", "lead",
        "log", "metal", "rate", "review", "run", "score", "sign", "song",
        "spec", "spread", "style", "summary", "tear", "term", "time", "title",
        "work",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        let index = FileViewIndex.build(from: context.tree)
        let analyzer = SheetAnalyzer(index: index)

        var findings: [Finding] = []
        var presentedViewNames: Set<String> = []

        // 1. Evaluate all explicit `.sheet` and `.fullScreenCover` presentation sites.
        for modalCall in index.modalCalls {
            guard let contentNode = Self.modalContentNode(of: modalCall.call) else {
                continue
            }

            let directViews = analyzer.referencedViewNames(
                in: contentNode,
                enclosingType: modalCall.enclosingType
            )
            presentedViewNames.formUnion(directViews)

            if analyzer.findUnenclosedForm(
                in: contentNode,
                enclosingType: modalCall.enclosingType
            ) != nil,
               let finding = context.makeFinding(rule: self, node: modalCall.call) {
                findings.append(finding)
            }
        }

        // 2. Evaluate standalone modal sheet `View` structs not already hosted in a
        //    navigation container or presented by a `.sheet`/`.fullScreenCover` call in this file.
        for viewInfo in index.orderedViews {
            if index.hostedInNavigationContainer.contains(viewInfo.name)
                || presentedViewNames.contains(viewInfo.name) {
                continue
            }
            guard let bodyNode = viewInfo.bodyNode else { continue }

            let isModalSheet = Self.hasModalSheetName(viewInfo.name)
                || analyzer.usesSheetPresentationModifier(in: bodyNode, enclosingType: viewInfo.name)
            guard isModalSheet else { continue }

            if let formNode = analyzer.findUnenclosedForm(
                in: bodyNode,
                enclosingType: viewInfo.name,
                visitedViews: [viewInfo.name]
            ) {
                let anchor: Syntax = Self.isNode(Syntax(formNode), inside: Syntax(viewInfo.decl))
                    ? Syntax(formNode)
                    : Syntax(viewInfo.decl.name)
                if let finding = context.makeFinding(rule: self, node: anchor) {
                    findings.append(finding)
                }
            }
        }

        return findings
    }

    // MARK: - Helpers

    private static func modalContentNode(of call: FunctionCallExprSyntax) -> Syntax? {
        if let contentTrailing = call.additionalTrailingClosures.first(where: { $0.label.text == "content" }) {
            return Syntax(contentTrailing.closure)
        }
        if let trailing = call.trailingClosure, call.additionalTrailingClosures.isEmpty {
            return Syntax(trailing)
        }
        if let contentArg = SyntaxHelpers.argument(labeled: "content", in: call) {
            return Syntax(contentArg)
        }
        if let lastTrailing = call.additionalTrailingClosures.last {
            return Syntax(lastTrailing.closure)
        }
        return nil
    }

    private static func hasModalSheetName(_ name: String) -> Bool {
        let tokens = camelCaseTokens(name)
        if tokens.contains("modal") {
            return true
        }
        for (idx, token) in tokens.enumerated() where token == "sheet" {
            if idx == 0 {
                return true
            }
            let prev = tokens[idx - 1]
            if !nonModalSheetPrefixes.contains(prev) {
                return true
            }
        }
        return false
    }

    private static func camelCaseTokens(_ identifier: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        let chars = Array(identifier)
        for i in chars.indices {
            let ch = chars[i]
            if ch == "_" || ch == "-" {
                if !current.isEmpty {
                    tokens.append(current.lowercased())
                    current = ""
                }
                continue
            }
            if ch.isUppercase && !current.isEmpty {
                let prev = chars[i - 1]
                let nextIsLower = (i + 1 < chars.count) && chars[i + 1].isLowercase
                if prev.isLowercase || prev.isNumber || (prev.isUppercase && nextIsLower) {
                    tokens.append(current.lowercased())
                    current = ""
                }
            }
            current.append(ch)
        }
        if !current.isEmpty {
            tokens.append(current.lowercased())
        }
        return tokens
    }

    private static func isNode(_ node: Syntax, inside ancestor: Syntax) -> Bool {
        var current: Syntax? = node
        while let cur = current {
            if cur.id == ancestor.id {
                return true
            }
            current = cur.parent
        }
        return false
    }

    fileprivate static func constructorTypeName(of call: FunctionCallExprSyntax) -> String? {
        if let decl = call.calledExpression.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text
        }
        if let generic = call.calledExpression.as(GenericSpecializationExprSyntax.self) {
            if let decl = generic.expression.as(DeclReferenceExprSyntax.self) {
                return decl.baseName.text
            }
            if let member = generic.expression.as(MemberAccessExprSyntax.self),
               member.base?.trimmedDescription == "SwiftUI" {
                return member.declName.baseName.text
            }
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self),
           member.base?.trimmedDescription == "SwiftUI" {
            return member.declName.baseName.text
        }
        return nil
    }

    fileprivate static func initReferenceTypeName(of expr: ExprSyntax) -> String? {
        guard let member = expr.as(MemberAccessExprSyntax.self),
              member.declName.baseName.text == "init",
              let base = member.base else {
            return nil
        }
        if let decl = base.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text
        }
        if let generic = base.as(GenericSpecializationExprSyntax.self),
           let decl = generic.expression.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text
        }
        return nil
    }

    fileprivate static func helperReferenceName(of expr: ExprSyntax) -> String? {
        if let decl = expr.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text
        }
        if let member = expr.as(MemberAccessExprSyntax.self),
           member.base?.trimmedDescription == "self" {
            return member.declName.baseName.text
        }
        return nil
    }

    fileprivate static func enclosingTypeName(of node: some SyntaxProtocol) -> String? {
        var current: Syntax? = node.parent
        while let parent = current {
            if let decl = parent.as(StructDeclSyntax.self) {
                return decl.name.text
            }
            if let ext = parent.as(ExtensionDeclSyntax.self) {
                return ext.extendedType.trimmedDescription
                    .split(separator: ".").last.map(String.init)
            }
            current = parent.parent
        }
        return nil
    }

    // MARK: - File Index

    private struct ViewStructInfo {
        let name: String
        let decl: StructDeclSyntax
        var conformsToView: Bool
        var bodyNode: Syntax?
        var helperProperties: [String: Syntax] = [:]
        var helperMethods: [String: Syntax] = [:]
    }

    private struct ModalCallSite {
        let call: FunctionCallExprSyntax
        let enclosingType: String?
    }

    private struct FileViewIndex {
        let viewsByName: [String: ViewStructInfo]
        let orderedViews: [ViewStructInfo]
        let modalCalls: [ModalCallSite]
        let hostedInNavigationContainer: Set<String>

        static func build(from tree: SourceFileSyntax) -> FileViewIndex {
            let declCollector = DeclCollector()
            declCollector.walk(tree)

            var viewsByName: [String: ViewStructInfo] = [:]
            var orderedNames: [String] = []

            for structDecl in declCollector.structs {
                let name = structDecl.name.text
                let conforms = Self.inheritsView(structDecl.inheritanceClause)
                var info = ViewStructInfo(
                    name: name,
                    decl: structDecl,
                    conformsToView: conforms,
                    bodyNode: nil
                )
                Self.collectMembers(from: structDecl.memberBlock.members, into: &info)
                if viewsByName[name] == nil {
                    orderedNames.append(name)
                }
                viewsByName[name] = info
            }

            for extDecl in declCollector.extensions {
                let extName = extDecl.extendedType.trimmedDescription
                    .split(separator: ".").last.map(String.init) ?? ""
                guard var info = viewsByName[extName] else { continue }
                if Self.inheritsView(extDecl.inheritanceClause) {
                    info.conformsToView = true
                }
                Self.collectMembers(from: extDecl.memberBlock.members, into: &info)
                viewsByName[extName] = info
            }

            let viewOnlyMap = viewsByName.filter { $0.value.conformsToView }
            let orderedViews = orderedNames.compactMap { viewOnlyMap[$0] }
            let knownViewNames = Set(viewOnlyMap.keys)

            let usageCollector = UsageCollector(knownViewNames: knownViewNames)
            usageCollector.walk(tree)

            return FileViewIndex(
                viewsByName: viewOnlyMap,
                orderedViews: orderedViews,
                modalCalls: usageCollector.modalCalls,
                hostedInNavigationContainer: usageCollector.hostedInNavigationContainer
            )
        }

        private static func inheritsView(_ clause: InheritanceClauseSyntax?) -> Bool {
            clause?.inheritedTypes.contains { inherited in
                let trimmed = inherited.type.trimmedDescription
                return trimmed == "View" || trimmed.hasSuffix(".View")
            } ?? false
        }

        private static func collectMembers(
            from members: MemberBlockItemListSyntax,
            into info: inout ViewStructInfo
        ) {
            for item in members {
                if let varDecl = item.decl.as(VariableDeclSyntax.self) {
                    for binding in varDecl.bindings {
                        guard let ident = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text,
                              let accessor = binding.accessorBlock else {
                            continue
                        }
                        if ident == "body" {
                            info.bodyNode = Syntax(accessor)
                        } else {
                            info.helperProperties[ident] = Syntax(accessor)
                        }
                    }
                } else if let funcDecl = item.decl.as(FunctionDeclSyntax.self),
                          let body = funcDecl.body {
                    info.helperMethods[funcDecl.name.text] = Syntax(body)
                }
            }
        }
    }

    private final class DeclCollector: SyntaxVisitor {
        var structs: [StructDeclSyntax] = []
        var extensions: [ExtensionDeclSyntax] = []

        init() {
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            structs.append(node)
            return .visitChildren
        }

        override func visit(_ node: ExtensionDeclSyntax) -> SyntaxVisitorContinueKind {
            extensions.append(node)
            return .visitChildren
        }
    }

    private final class UsageCollector: SyntaxVisitor {
        let knownViewNames: Set<String>
        var modalCalls: [ModalCallSite] = []
        var hostedInNavigationContainer: Set<String> = []
        private var navigationDepth = 0

        init(knownViewNames: Set<String>) {
            self.knownViewNames = knownViewNames
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            let callee = SyntaxHelpers.calleeName(of: node)

            if let callee, SheetFormWithoutNavStackRule.presentedModalModifiers.contains(callee) {
                modalCalls.append(
                    ModalCallSite(
                        call: node,
                        enclosingType: SheetFormWithoutNavStackRule.enclosingTypeName(of: node)
                    )
                )
            }

            // Modal presentation modifiers start a fresh presentation hierarchy (navigationDepth = 0)
            // for their arguments and trailing closures, while keeping the current depth for their base.
            if let callee, SheetFormWithoutNavStackRule.nestedPresentationModifiers.contains(callee) {
                if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                   let base = member.base {
                    walk(base)
                }
                let savedDepth = navigationDepth
                navigationDepth = 0
                walk(node.arguments)
                if let trailing = node.trailingClosure {
                    walk(trailing)
                }
                for extra in node.additionalTrailingClosures {
                    walk(extra.closure)
                }
                navigationDepth = savedDepth
                return .skipChildren
            }

            // `.navigationDestination(...)` hosts its destination closure inside a navigation stack.
            if let callee, SheetFormWithoutNavStackRule.navigationHostModifiers.contains(callee) {
                if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                   let base = member.base {
                    walk(base)
                }
                navigationDepth += 1
                walk(node.arguments)
                if let trailing = node.trailingClosure {
                    walk(trailing)
                }
                for extra in node.additionalTrailingClosures {
                    walk(extra.closure)
                }
                navigationDepth -= 1
                return .skipChildren
            }

            // `NavigationStack`, `NavigationSplitView`, `NavigationLink` host their content inside a navigation container.
            if let ctorName = SheetFormWithoutNavStackRule.constructorTypeName(of: node),
               SheetFormWithoutNavStackRule.navigationContainers.contains(ctorName) || ctorName == "NavigationLink" {
                navigationDepth += 1
                walk(node.arguments)
                if let trailing = node.trailingClosure {
                    walk(trailing)
                }
                for extra in node.additionalTrailingClosures {
                    walk(extra.closure)
                }
                navigationDepth -= 1
                return .skipChildren
            }

            if navigationDepth > 0,
               let ctorName = SheetFormWithoutNavStackRule.constructorTypeName(of: node),
               knownViewNames.contains(ctorName) {
                hostedInNavigationContainer.insert(ctorName)
            }

            return .visitChildren
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if navigationDepth > 0,
               let initType = SheetFormWithoutNavStackRule.initReferenceTypeName(of: ExprSyntax(node)),
               knownViewNames.contains(initType) {
                hostedInNavigationContainer.insert(initType)
            }
            return .visitChildren
        }
    }

    // MARK: - Modal & Form Analysis

    private final class SheetAnalyzer {
        let index: FileViewIndex

        init(index: FileViewIndex) {
            self.index = index
        }

        func findUnenclosedForm(
            in node: Syntax,
            enclosingType: String?,
            visitedViews: Set<String> = [],
            visitedHelpers: Set<String> = []
        ) -> FunctionCallExprSyntax? {
            // Handle direct function/initializer references passed to `content:`.
            if let expr = node.as(ExprSyntax.self), !expr.is(ClosureExprSyntax.self) {
                if let initType = SheetFormWithoutNavStackRule.initReferenceTypeName(of: expr),
                   !visitedViews.contains(initType),
                   let viewInfo = index.viewsByName[initType],
                   let bodyNode = viewInfo.bodyNode {
                    var nextViews = visitedViews
                    nextViews.insert(initType)
                    return findUnenclosedForm(
                        in: bodyNode,
                        enclosingType: initType,
                        visitedViews: nextViews,
                        visitedHelpers: visitedHelpers
                    )
                }
                if let helperName = SheetFormWithoutNavStackRule.helperReferenceName(of: expr),
                   let owner = enclosingType,
                   let viewInfo = index.viewsByName[owner],
                   let helperBody = viewInfo.helperMethods[helperName] ?? viewInfo.helperProperties[helperName] {
                    let key = "\(owner).\(helperName)"
                    if !visitedHelpers.contains(key) {
                        var nextHelpers = visitedHelpers
                        nextHelpers.insert(key)
                        return findUnenclosedForm(
                            in: helperBody,
                            enclosingType: owner,
                            visitedViews: visitedViews,
                            visitedHelpers: nextHelpers
                        )
                    }
                }
            }

            let finder = UnenclosedFormFinder(
                analyzer: self,
                enclosingType: enclosingType,
                visitedViews: visitedViews,
                visitedHelpers: visitedHelpers
            )
            finder.walk(node)
            return finder.foundForm
        }

        func usesSheetPresentationModifier(
            in node: Syntax,
            enclosingType: String?,
            visitedHelpers: Set<String> = []
        ) -> Bool {
            let finder = SheetModifierFinder(
                analyzer: self,
                enclosingType: enclosingType,
                visitedHelpers: visitedHelpers
            )
            finder.walk(node)
            return finder.found
        }

        func referencedViewNames(
            in node: Syntax,
            enclosingType: String?,
            visitedHelpers: Set<String> = []
        ) -> Set<String> {
            if let expr = node.as(ExprSyntax.self), !expr.is(ClosureExprSyntax.self) {
                if let initType = SheetFormWithoutNavStackRule.initReferenceTypeName(of: expr),
                   index.viewsByName[initType] != nil {
                    return [initType]
                }
            }
            let collector = ReferencedViewCollector(
                analyzer: self,
                enclosingType: enclosingType,
                visitedHelpers: visitedHelpers
            )
            collector.walk(node)
            return collector.viewNames
        }
    }

    private final class UnenclosedFormFinder: SyntaxVisitor {
        let analyzer: SheetAnalyzer
        let enclosingType: String?
        let visitedViews: Set<String>
        let visitedHelpers: Set<String>
        var foundForm: FunctionCallExprSyntax?

        init(
            analyzer: SheetAnalyzer,
            enclosingType: String?,
            visitedViews: Set<String>,
            visitedHelpers: Set<String>
        ) {
            self.analyzer = analyzer
            self.enclosingType = enclosingType
            self.visitedViews = visitedViews
            self.visitedHelpers = visitedHelpers
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            if foundForm != nil { return .skipChildren }

            let callee = SyntaxHelpers.calleeName(of: node)

            // Do not descend into nested modal closures; only walk the receiver expression.
            if let callee, SheetFormWithoutNavStackRule.nestedPresentationModifiers.contains(callee) {
                if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                   let base = member.base {
                    walk(base)
                }
                return .skipChildren
            }

            // Forms inside NavigationStack or NavigationSplitView are properly enclosed.
            if let ctorName = SheetFormWithoutNavStackRule.constructorTypeName(of: node),
               SheetFormWithoutNavStackRule.navigationContainers.contains(ctorName) {
                return .skipChildren
            }

            // Direct SwiftUI Form(...) call without enclosing NavigationStack.
            if let ctorName = SheetFormWithoutNavStackRule.constructorTypeName(of: node),
               ctorName == "Form" {
                foundForm = node
                return .skipChildren
            }

            // Same-file View struct instantiation.
            if let ctorName = SheetFormWithoutNavStackRule.constructorTypeName(of: node),
               !visitedViews.contains(ctorName),
               let viewInfo = analyzer.index.viewsByName[ctorName],
               let bodyNode = viewInfo.bodyNode {
                var nextViews = visitedViews
                nextViews.insert(ctorName)
                if let nested = analyzer.findUnenclosedForm(
                    in: bodyNode,
                    enclosingType: ctorName,
                    visitedViews: nextViews,
                    visitedHelpers: visitedHelpers
                ) {
                    foundForm = nested
                    return .skipChildren
                }
            }

            // Same-struct helper method call (e.g., `formContent()` or `self.formContent()`).
            if let owner = enclosingType,
               let helperName = SheetFormWithoutNavStackRule.helperReferenceName(of: node.calledExpression),
               let viewInfo = analyzer.index.viewsByName[owner],
               let helperBody = viewInfo.helperMethods[helperName] {
                let key = "\(owner).\(helperName)()"
                if !visitedHelpers.contains(key) {
                    var nextHelpers = visitedHelpers
                    nextHelpers.insert(key)
                    if let nested = analyzer.findUnenclosedForm(
                        in: helperBody,
                        enclosingType: owner,
                        visitedViews: visitedViews,
                        visitedHelpers: nextHelpers
                    ) {
                        foundForm = nested
                        return .skipChildren
                    }
                }
            }

            return .visitChildren
        }

        override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
            if foundForm != nil { return .skipChildren }
            // Skip if this identifier is the callee of a function call or member access base handled elsewhere.
            if let parentCall = node.parent?.as(FunctionCallExprSyntax.self),
               parentCall.calledExpression.id == node.id {
                return .skipChildren
            }
            if let parentMember = node.parent?.as(MemberAccessExprSyntax.self),
               parentMember.base?.id == node.id {
                return .visitChildren
            }
            checkHelperProperty(named: node.baseName.text)
            return .visitChildren
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if foundForm != nil { return .skipChildren }
            if let parentCall = node.parent?.as(FunctionCallExprSyntax.self),
               parentCall.calledExpression.id == node.id {
                return .visitChildren
            }
            if node.base?.trimmedDescription == "self" {
                checkHelperProperty(named: node.declName.baseName.text)
            }
            return .visitChildren
        }

        private func checkHelperProperty(named name: String) {
            guard let owner = enclosingType,
                  let viewInfo = analyzer.index.viewsByName[owner],
                  let helperBody = viewInfo.helperProperties[name] else {
                return
            }
            let key = "\(owner).\(name)"
            guard !visitedHelpers.contains(key) else { return }
            var nextHelpers = visitedHelpers
            nextHelpers.insert(key)
            if let nested = analyzer.findUnenclosedForm(
                in: helperBody,
                enclosingType: owner,
                visitedViews: visitedViews,
                visitedHelpers: nextHelpers
            ) {
                foundForm = nested
            }
        }
    }

    private final class SheetModifierFinder: SyntaxVisitor {
        let analyzer: SheetAnalyzer
        let enclosingType: String?
        let visitedHelpers: Set<String>
        var found = false

        init(
            analyzer: SheetAnalyzer,
            enclosingType: String?,
            visitedHelpers: Set<String>
        ) {
            self.analyzer = analyzer
            self.enclosingType = enclosingType
            self.visitedHelpers = visitedHelpers
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            let callee = SyntaxHelpers.calleeName(of: node)

            // Do not inspect modifiers inside nested `.sheet`/`.fullScreenCover`/`.popover`/`.inspector` closures.
            if let callee, SheetFormWithoutNavStackRule.nestedPresentationModifiers.contains(callee) {
                if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                   let base = member.base {
                    walk(base)
                }
                return .skipChildren
            }

            if let callee, SheetFormWithoutNavStackRule.sheetPresentationModifiers.contains(callee) {
                found = true
                return .skipChildren
            }

            if let owner = enclosingType,
               let helperName = SheetFormWithoutNavStackRule.helperReferenceName(of: node.calledExpression),
               let viewInfo = analyzer.index.viewsByName[owner],
               let helperBody = viewInfo.helperMethods[helperName] {
                let key = "\(owner).\(helperName)()"
                if !visitedHelpers.contains(key) {
                    var nextHelpers = visitedHelpers
                    nextHelpers.insert(key)
                    if analyzer.usesSheetPresentationModifier(
                        in: helperBody,
                        enclosingType: owner,
                        visitedHelpers: nextHelpers
                    ) {
                        found = true
                        return .skipChildren
                    }
                }
            }

            return .visitChildren
        }

        override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            if let parentCall = node.parent?.as(FunctionCallExprSyntax.self),
               parentCall.calledExpression.id == node.id {
                return .skipChildren
            }
            checkHelperProperty(named: node.baseName.text)
            return .visitChildren
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            if let parentCall = node.parent?.as(FunctionCallExprSyntax.self),
               parentCall.calledExpression.id == node.id {
                return .visitChildren
            }
            if node.base?.trimmedDescription == "self" {
                checkHelperProperty(named: node.declName.baseName.text)
            }
            return .visitChildren
        }

        private func checkHelperProperty(named name: String) {
            guard let owner = enclosingType,
                  let viewInfo = analyzer.index.viewsByName[owner],
                  let helperBody = viewInfo.helperProperties[name] else {
                return
            }
            let key = "\(owner).\(name)"
            guard !visitedHelpers.contains(key) else { return }
            var nextHelpers = visitedHelpers
            nextHelpers.insert(key)
            if analyzer.usesSheetPresentationModifier(
                in: helperBody,
                enclosingType: owner,
                visitedHelpers: nextHelpers
            ) {
                found = true
            }
        }
    }

    private final class ReferencedViewCollector: SyntaxVisitor {
        let analyzer: SheetAnalyzer
        let enclosingType: String?
        let visitedHelpers: Set<String>
        var viewNames: Set<String> = []

        init(
            analyzer: SheetAnalyzer,
            enclosingType: String?,
            visitedHelpers: Set<String>
        ) {
            self.analyzer = analyzer
            self.enclosingType = enclosingType
            self.visitedHelpers = visitedHelpers
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            let callee = SyntaxHelpers.calleeName(of: node)
            if let callee, SheetFormWithoutNavStackRule.nestedPresentationModifiers.contains(callee) {
                if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                   let base = member.base {
                    walk(base)
                }
                return .skipChildren
            }

            if let ctorName = SheetFormWithoutNavStackRule.constructorTypeName(of: node),
               analyzer.index.viewsByName[ctorName] != nil {
                viewNames.insert(ctorName)
            }

            if let owner = enclosingType,
               let helperName = SheetFormWithoutNavStackRule.helperReferenceName(of: node.calledExpression),
               let viewInfo = analyzer.index.viewsByName[owner],
               let helperBody = viewInfo.helperMethods[helperName] {
                let key = "\(owner).\(helperName)()"
                if !visitedHelpers.contains(key) {
                    var nextHelpers = visitedHelpers
                    nextHelpers.insert(key)
                    viewNames.formUnion(
                        analyzer.referencedViewNames(
                            in: helperBody,
                            enclosingType: owner,
                            visitedHelpers: nextHelpers
                        )
                    )
                }
            }

            return .visitChildren
        }

        override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
            if let parentCall = node.parent?.as(FunctionCallExprSyntax.self),
               parentCall.calledExpression.id == node.id {
                return .skipChildren
            }
            if let owner = enclosingType,
               let viewInfo = analyzer.index.viewsByName[owner],
               let helperBody = viewInfo.helperProperties[node.baseName.text] {
                let key = "\(owner).\(node.baseName.text)"
                if !visitedHelpers.contains(key) {
                    var nextHelpers = visitedHelpers
                    nextHelpers.insert(key)
                    viewNames.formUnion(
                        analyzer.referencedViewNames(
                            in: helperBody,
                            enclosingType: owner,
                            visitedHelpers: nextHelpers
                        )
                    )
                }
            }
            return .visitChildren
        }
    }
}
