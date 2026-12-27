import SwiftSyntax

public struct SizeClassStackSwapRule: LickableRule {
    public let id = "LK-A02"
    public let name = "State-destroying VStack/HStack branch on horizontalSizeClass"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "app-resizability")
    public let summary = "Branching `if horizontalSizeClass == .compact { VStack } else { HStack }` destroys child `@State` and causes jarring jumps during rotation, Split View, or fold/unfold."
    public let fix = "Use `AnyLayout` switching between `VStackLayout` and `HStackLayout` so SwiftUI preserves child identity and animates smoothly."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: SizeClassStackSwapRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: SizeClassStackSwapRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: IfExprSyntax) -> SyntaxVisitorContinueKind {
                guard let elseBody = node.elseBody else { return .visitChildren }
                guard SizeClassStackSwapRule.isAdaptiveCondition(node.conditions, at: node) else {
                    return .visitChildren
                }

                let thenText = node.body.trimmedDescription
                let elseText = elseBody.trimmedDescription
                if thenText.contains("AnyLayout") || elseText.contains("AnyLayout") {
                    return .visitChildren
                }

                if let thenStack = SizeClassStackSwapRule.firstStackKind(in: node.body),
                   let elseStack = SizeClassStackSwapRule.firstStackKind(in: elseBody),
                   thenStack != elseStack,
                   let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }

            override func visit(_ node: SwitchExprSyntax) -> SyntaxVisitorContinueKind {
                guard SizeClassStackSwapRule.isAdaptiveCondition(node.subject, at: node) else {
                    return .visitChildren
                }
                if node.trimmedDescription.contains("AnyLayout") {
                    return .visitChildren
                }

                var kinds: Set<StackKind> = []
                for element in node.cases {
                    guard let switchCase = element.as(SwitchCaseSyntax.self) else { continue }
                    if let kind = SizeClassStackSwapRule.firstStackKind(in: switchCase.statements) {
                        kinds.insert(kind)
                    }
                }

                if kinds.contains(.vStack) && kinds.contains(.hStack),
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

    private enum StackKind: Hashable {
        case vStack
        case hStack
    }

    private static let adaptiveEnvironmentKeyPaths: Set<String> = [
        "horizontalSizeClass",
        "verticalSizeClass",
        "dynamicTypeSize",
    ]

    fileprivate static let adaptiveDirectIdentifiers: Set<String> = [
        "horizontalSizeClass",
        "verticalSizeClass",
        "dynamicTypeSize",
        "isAccessibilitySize",
    ]

    private static let adaptiveTypeNames: Set<String> = [
        "UserInterfaceSizeClass",
        "DynamicTypeSize",
    ]

    private static func isAdaptiveCondition(
        _ conditionNode: some SyntaxProtocol,
        at anchor: some SyntaxProtocol
    ) -> Bool {
        let refs = referencedIdentifiers(in: conditionNode)
        if !refs.isDisjoint(with: adaptiveDirectIdentifiers) {
            return true
        }
        let visibleAdaptiveNames = collectAdaptiveIdentifiers(from: anchor)
        return !refs.isDisjoint(with: visibleAdaptiveNames)
    }

    private static func collectAdaptiveIdentifiers(from node: some SyntaxProtocol) -> Set<String> {
        var adaptiveNames = adaptiveDirectIdentifiers
        var derivedCandidates: [(name: String, expr: ExprSyntax)] = []

        var current: Syntax? = node.parent
        while let parent = current {
            if let statements = parent.as(CodeBlockItemListSyntax.self) {
                for item in statements {
                    if let varDecl = item.item.as(VariableDeclSyntax.self) {
                        collectFromVariableDecl(
                            varDecl,
                            adaptiveNames: &adaptiveNames,
                            derivedCandidates: &derivedCandidates
                        )
                    }
                }
            } else if let members = parent.as(MemberBlockItemListSyntax.self) {
                for member in members {
                    if let varDecl = member.decl.as(VariableDeclSyntax.self) {
                        collectFromVariableDecl(
                            varDecl,
                            adaptiveNames: &adaptiveNames,
                            derivedCandidates: &derivedCandidates
                        )
                    }
                }
            } else if let funcDecl = parent.as(FunctionDeclSyntax.self) {
                for param in funcDecl.signature.parameterClause.parameters {
                    if isAdaptiveType(param.type) {
                        let name = (param.secondName ?? param.firstName).text
                        if name != "_" {
                            adaptiveNames.insert(name)
                        }
                    }
                }
            }
            current = parent.parent
        }

        var changed = true
        while changed {
            changed = false
            for candidate in derivedCandidates where !adaptiveNames.contains(candidate.name) {
                let refs = referencedIdentifiers(in: candidate.expr)
                if !refs.isDisjoint(with: adaptiveNames) {
                    adaptiveNames.insert(candidate.name)
                    changed = true
                }
            }
        }

        return adaptiveNames
    }

    private static func collectFromVariableDecl(
        _ varDecl: VariableDeclSyntax,
        adaptiveNames: inout Set<String>,
        derivedCandidates: inout [(name: String, expr: ExprSyntax)]
    ) {
        let hasAdaptiveEnv = varDecl.attributes.contains { isAdaptiveEnvironmentAttribute($0) }

        for binding in varDecl.bindings {
            guard let ident = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else {
                continue
            }
            if hasAdaptiveEnv || (binding.typeAnnotation.map { isAdaptiveType($0.type) } ?? false) {
                adaptiveNames.insert(ident)
                continue
            }

            if let typeText = binding.typeAnnotation?.type.trimmedDescription,
               typeText.contains("View") {
                continue
            }

            let expr: ExprSyntax?
            if let initExpr = binding.initializer?.value {
                expr = initExpr
            } else if let accessorBlock = binding.accessorBlock {
                expr = singleGetterExpression(in: accessorBlock)
            } else {
                expr = nil
            }

            if let expr {
                let exprText = expr.trimmedDescription
                if !exprText.contains("AnyLayout")
                    && !exprText.contains("VStack")
                    && !exprText.contains("HStack") {
                    derivedCandidates.append((name: ident, expr: expr))
                }
            }
        }
    }

    private static func isAdaptiveEnvironmentAttribute(_ element: AttributeListSyntax.Element) -> Bool {
        guard let attr = element.as(AttributeSyntax.self) else { return false }
        let attrName = attr.attributeName.trimmedDescription
        guard attrName == "Environment" || attrName == "SwiftUI.Environment" else { return false }
        guard let args = attr.arguments else { return false }
        let finder = KeyPathPropertyFinder()
        finder.walk(args)
        return !finder.names.isDisjoint(with: adaptiveEnvironmentKeyPaths)
    }

    private static func isAdaptiveType(_ type: TypeSyntax) -> Bool {
        let finder = TypeNameFinder()
        finder.walk(type)
        return !finder.names.isDisjoint(with: adaptiveTypeNames)
    }

    private static func singleGetterExpression(in accessorBlock: AccessorBlockSyntax) -> ExprSyntax? {
        switch accessorBlock.accessors {
        case .getter(let statements):
            return singleExpression(in: statements)
        case .accessors(let accessors):
            for accessor in accessors where accessor.accessorSpecifier.text == "get" {
                if let statements = accessor.body?.statements {
                    return singleExpression(in: statements)
                }
            }
            return nil
        }
    }

    private static func singleExpression(in statements: CodeBlockItemListSyntax) -> ExprSyntax? {
        guard statements.count == 1, let item = statements.first?.item else {
            return nil
        }
        if let expr = item.as(ExprSyntax.self) {
            return expr
        }
        if let ret = item.as(ReturnStmtSyntax.self) {
            return ret.expression
        }
        return nil
    }

    private static func referencedIdentifiers(in node: some SyntaxProtocol) -> Set<String> {
        let collector = ReferencedIdentifierCollector()
        collector.walk(node)
        return collector.identifiers
    }

    private static func firstStackKind(in node: some SyntaxProtocol) -> StackKind? {
        let finder = FirstStackFinder()
        finder.walk(node)
        return finder.kind
    }

    private final class FirstStackFinder: SyntaxVisitor {
        var kind: StackKind?

        init() {
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            if kind != nil { return .skipChildren }
            switch SyntaxHelpers.calleeName(of: node) {
            case "VStack":
                kind = .vStack
                return .skipChildren
            case "HStack":
                kind = .hStack
                return .skipChildren
            default:
                return .visitChildren
            }
        }
    }

    private final class ReferencedIdentifierCollector: SyntaxVisitor {
        var identifiers: Set<String> = []

        init() {
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
            identifiers.insert(node.baseName.text)
            return .visitChildren
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            let memberName = node.declName.baseName.text
            if let base = node.base {
                let baseText = base.trimmedDescription
                if baseText == "self"
                    || baseText == "Self"
                    || SizeClassStackSwapRule.adaptiveDirectIdentifiers.contains(memberName) {
                    identifiers.insert(memberName)
                }
            }
            return .visitChildren
        }
    }

    private final class KeyPathPropertyFinder: SyntaxVisitor {
        var names: Set<String> = []

        init() {
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: KeyPathPropertyComponentSyntax) -> SyntaxVisitorContinueKind {
            names.insert(node.declName.baseName.text)
            return .visitChildren
        }
    }

    private final class TypeNameFinder: SyntaxVisitor {
        var names: Set<String> = []

        init() {
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: IdentifierTypeSyntax) -> SyntaxVisitorContinueKind {
            names.insert(node.name.text)
            return .visitChildren
        }

        override func visit(_ node: MemberTypeSyntax) -> SyntaxVisitorContinueKind {
            names.insert(node.name.text)
            return .visitChildren
        }
    }
}
