import SwiftSyntax

public struct FixedColumnGridRule: LickableRule {
    public let id = "LK-A01"
    public let name = "Fixed-column LazyVGrid instead of adaptive GridItem"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "app-resizability")
    public let summary = "Hardcoding a fixed column count in `LazyVGrid` prevents smooth reflow across compact iPhone, landscape, iPad Split View, and AX Dynamic Type."
    public let fix = "Replace fixed `Array(repeating: GridItem(.flexible()), count: N)` or repeated `GridItem(.fixed(...))` columns with `[GridItem(.adaptive(minimum: 160))]`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: FixedColumnGridRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: FixedColumnGridRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "LazyVGrid",
                      let columnsExpr = SyntaxHelpers.argument(labeled: "columns", in: node) else {
                    return .visitChildren
                }
                let resolved = FixedColumnGridRule.resolveColumnsExpr(columnsExpr, from: node)
                let text = resolved.expr.trimmedDescription
                if text.contains(".adaptive(") {
                    return .visitChildren
                }
                let isGridItemExpr = text.contains("GridItem")
                    || text.contains(".fixed(")
                    || text.contains(".flexible(")
                    || resolved.isGridItemTyped
                let hasRepeating = text.contains("Array(repeating:") && isGridItemExpr
                let hasMultipleFixedOrFlexible: Bool = {
                    guard let arr = resolved.expr.as(ArrayExprSyntax.self) else { return false }
                    return arr.elements.count >= 2 && isGridItemExpr
                }()

                if (hasRepeating || hasMultipleFixedOrFlexible),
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

    private struct ResolvedColumns {
        let expr: ExprSyntax
        let isGridItemTyped: Bool
    }

    private static func resolveColumnsExpr(
        _ expr: ExprSyntax,
        from node: some SyntaxProtocol
    ) -> ResolvedColumns {
        guard let identifier = referencedIdentifier(of: expr) else {
            return ResolvedColumns(expr: expr, isGridItemTyped: false)
        }

        var current: Syntax? = node.parent
        while let parent = current {
            if let statements = parent.as(CodeBlockItemListSyntax.self) {
                for item in statements {
                    if let varDecl = item.item.as(VariableDeclSyntax.self),
                       let resolved = matchingBindingValue(named: identifier, in: varDecl) {
                        return resolved
                    }
                }
            } else if let members = parent.as(MemberBlockItemListSyntax.self) {
                for member in members {
                    if let varDecl = member.decl.as(VariableDeclSyntax.self),
                       let resolved = matchingBindingValue(named: identifier, in: varDecl) {
                        return resolved
                    }
                }
            }
            current = parent.parent
        }

        return ResolvedColumns(expr: expr, isGridItemTyped: false)
    }

    private static func referencedIdentifier(of expr: ExprSyntax) -> String? {
        if let decl = expr.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text
        }
        if let member = expr.as(MemberAccessExprSyntax.self) {
            if let base = member.base {
                let baseText = base.trimmedDescription
                if baseText == "self" || baseText == "Self" {
                    return member.declName.baseName.text
                }
                return nil
            }
            return member.declName.baseName.text
        }
        return nil
    }

    private static func matchingBindingValue(
        named name: String,
        in varDecl: VariableDeclSyntax
    ) -> ResolvedColumns? {
        for binding in varDecl.bindings {
            guard let identPattern = binding.pattern.as(IdentifierPatternSyntax.self),
                  identPattern.identifier.text == name else {
                continue
            }
            let isGridItemTyped = binding.typeAnnotation?.type.trimmedDescription.contains("GridItem") ?? false
            if let initExpr = binding.initializer?.value {
                return ResolvedColumns(expr: initExpr, isGridItemTyped: isGridItemTyped)
            }
            if let accessorBlock = binding.accessorBlock,
               let getterExpr = singleGetterExpression(in: accessorBlock) {
                return ResolvedColumns(expr: getterExpr, isGridItemTyped: isGridItemTyped)
            }
        }
        return nil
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
}
