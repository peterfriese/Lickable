import SwiftSyntax

public struct UnscaledCustomFontRule: LickableRule {
    public let id = "LK-T03"
    public let name = "Unscaled Font.custom disables or omits Dynamic Type scaling"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "typography")
    public let summary = "`Font.custom(_:size:)` without `relativeTo:` and `Font.custom(_:fixedSize:)` do not scale custom typography proportionally with an explicit Dynamic Type text style."
    public let fix = "Use `Font.custom(\"MyFont\", size: 17, relativeTo: .body)` (or scale the size with `@ScaledMetric`) so custom typography scales proportionally with Dynamic Type."

    private static let fontModifierChainNames: Set<String> = [
        "bold", "italic", "monospaced", "monospacedDigit", "smallCaps",
        "lowercaseSmallCaps", "uppercaseSmallCaps", "weight", "width", "leading",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: UnscaledCustomFontRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: UnscaledCustomFontRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "custom",
                      node.trailingClosure == nil,
                      !SyntaxHelpers.hasArgument(labeled: "relativeTo", in: node) else {
                    return .visitChildren
                }

                let args = Array(node.arguments)
                guard args.count == 2,
                      args[0].label == nil,
                      let sizeLabel = args[1].label?.text,
                      sizeLabel == "size" || sizeLabel == "fixedSize" else {
                    return .visitChildren
                }

                guard UnscaledCustomFontRule.isFontCustomCall(node) else {
                    return .visitChildren
                }

                let sizeExpr = args[1].expression
                if UnscaledCustomFontRule.isDynamicallyScaledSize(sizeExpr, at: node) {
                    return .visitChildren
                }

                let messageOverride: String? = sizeLabel == "fixedSize"
                    ? "`Font.custom(_:fixedSize:)` fixes the point size and stops scaling with Dynamic Type."
                    : nil

                if let finding = context.makeFinding(rule: rule, node: node, messageOverride: messageOverride) {
                    findings.append(finding)
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }

    private static func isFontCustomCall(_ node: FunctionCallExprSyntax) -> Bool {
        if let member = node.calledExpression.as(MemberAccessExprSyntax.self) {
            if let base = member.base {
                let baseText = base.trimmedDescription
                if baseText == "Font" || baseText == "SwiftUI.Font" {
                    return true
                }
                if baseText == "Self" && isInsideFontExtension(node) {
                    return true
                }
                return false
            }
            return isImplicitFontContext(node)
        }

        if node.calledExpression.is(DeclReferenceExprSyntax.self) {
            return isInsideFontExtension(node)
        }

        return false
    }

    private static func isInsideFontExtension(_ node: some SyntaxProtocol) -> Bool {
        var current: Syntax? = node.parent
        while let parent = current {
            if let ext = parent.as(ExtensionDeclSyntax.self) {
                let extended = ext.extendedType.trimmedDescription
                if extended == "Font" || extended == "SwiftUI.Font" {
                    return true
                }
            }
            current = parent.parent
        }
        return false
    }

    private static func isFontType(_ type: TypeSyntax, inFontExtension: Bool) -> Bool {
        var unwrapped: TypeSyntax = type
        while true {
            if let opt = unwrapped.as(OptionalTypeSyntax.self) {
                unwrapped = opt.wrappedType
            } else if let iuo = unwrapped.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
                unwrapped = iuo.wrappedType
            } else {
                break
            }
        }
        let name = unwrapped.trimmedDescription
        if name == "Font" || name == "SwiftUI.Font" {
            return true
        }
        if inFontExtension && name == "Self" {
            return true
        }
        return false
    }

    private static func isEnvironmentFontKeyPath(_ expr: ExprSyntax) -> Bool {
        guard let keyPath = expr.as(KeyPathExprSyntax.self) else { return false }
        let components = Array(keyPath.components)
        guard let last = components.last,
              let prop = last.component.as(KeyPathPropertyComponentSyntax.self),
              prop.declName.baseName.text == "font" else {
            return false
        }
        if let root = keyPath.root?.trimmedDescription {
            return root == "EnvironmentValues" || root == "SwiftUI.EnvironmentValues"
        }
        return components.count == 1
    }

    private static func isImplicitFontContext(_ node: FunctionCallExprSyntax) -> Bool {
        let inFontExtension = isInsideFontExtension(node)
        let nodeSyntax = Syntax(node)
        var child: Syntax = nodeSyntax
        var current: Syntax? = node.parent

        while let parent = current {
            if let member = parent.as(MemberAccessExprSyntax.self),
               member.base?.id == child.id,
               let call = member.parent?.as(FunctionCallExprSyntax.self),
               call.calledExpression.id == member.id,
               fontModifierChainNames.contains(member.declName.baseName.text) {
                child = Syntax(call)
                current = call.parent
                continue
            }

            if let call = parent.as(FunctionCallExprSyntax.self) {
                guard let callee = SyntaxHelpers.calleeName(of: call) else { return false }
                if callee == "font" {
                    return true
                }
                if callee == "environment" {
                    let args = Array(call.arguments)
                    if args.count == 2,
                       isEnvironmentFontKeyPath(args[0].expression),
                       isDescendant(nodeSyntax, of: Syntax(args[1].expression)) {
                        return true
                    }
                }
                return false
            }

            if let seq = parent.as(SequenceExprSyntax.self) {
                let elements = Array(seq.elements)
                if let assignIndex = elements.firstIndex(where: { $0.is(AssignmentExprSyntax.self) }) {
                    guard let elemIndex = elements.firstIndex(where: { isDescendant(nodeSyntax, of: Syntax($0)) }),
                          elemIndex > assignIndex,
                          assignIndex > 0 else {
                        return false
                    }
                    let lhs = elements[assignIndex - 1]
                    if let lhsMember = lhs.as(MemberAccessExprSyntax.self),
                       lhsMember.declName.baseName.text == "font" {
                        return true
                    }
                    return false
                }

                // Allow walking through ternary (`? :`) or nil-coalescing (`??`) value branches
                if let ternaryIndex = elements.firstIndex(where: { $0.is(UnresolvedTernaryExprSyntax.self) }) {
                    if let elemIndex = elements.firstIndex(where: { isDescendant(nodeSyntax, of: Syntax($0)) }),
                       elemIndex < ternaryIndex {
                        return false
                    }
                }
                child = parent
                current = parent.parent
                continue
            }

            if let ternary = parent.as(TernaryExprSyntax.self) {
                if isDescendant(nodeSyntax, of: Syntax(ternary.condition)) {
                    return false
                }
                child = parent
                current = parent.parent
                continue
            }

            if let infix = parent.as(InfixOperatorExprSyntax.self) {
                if infix.operator.is(AssignmentExprSyntax.self) {
                    guard isDescendant(nodeSyntax, of: Syntax(infix.rightOperand)) else { return false }
                    if let lhsMember = infix.leftOperand.as(MemberAccessExprSyntax.self),
                       lhsMember.declName.baseName.text == "font" {
                        return true
                    }
                    return false
                }
                child = parent
                current = parent.parent
                continue
            }

            if let binding = parent.as(PatternBindingSyntax.self) {
                if let type = binding.typeAnnotation?.type {
                    return isFontType(type, inFontExtension: inFontExtension)
                }
                return false
            }

            if let fn = parent.as(FunctionDeclSyntax.self) {
                if let returnType = fn.signature.returnClause?.type {
                    return isFontType(returnType, inFontExtension: inFontExtension)
                }
                return false
            }

            if let sub = parent.as(SubscriptDeclSyntax.self) {
                return isFontType(sub.returnClause.type, inFontExtension: inFontExtension)
            }

            if let closure = parent.as(ClosureExprSyntax.self) {
                if let returnType = closure.signature?.returnClause?.type {
                    return isFontType(returnType, inFontExtension: inFontExtension)
                }
                return false
            }

            child = parent
            current = parent.parent
        }

        return false
    }

    private static func isDescendant(_ node: Syntax, of ancestor: Syntax) -> Bool {
        var current: Syntax? = node
        while let candidate = current {
            if candidate.id == ancestor.id {
                return true
            }
            current = candidate.parent
        }
        return false
    }

    private static func isDynamicallyScaledSize(
        _ sizeExpr: ExprSyntax,
        at node: FunctionCallExprSyntax
    ) -> Bool {
        if SyntaxHelpers.containsDescendantCall(named: ["scaledValue"], in: sizeExpr) {
            return true
        }

        let scaledMetricNames = enclosingScaledMetricPropertyNames(for: node)
        guard !scaledMetricNames.isEmpty else { return false }

        final class ScaledReferenceFinder: SyntaxVisitor {
            let names: Set<String>
            var found = false

            init(names: Set<String>) {
                self.names = names
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
                if found { return .skipChildren }
                if names.contains(node.baseName.text) {
                    found = true
                    return .skipChildren
                }
                return .visitChildren
            }

            override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
                if found { return .skipChildren }
                if node.base?.trimmedDescription == "self",
                   names.contains(node.declName.baseName.text) {
                    found = true
                    return .skipChildren
                }
                return .visitChildren
            }
        }

        let finder = ScaledReferenceFinder(names: scaledMetricNames)
        finder.walk(sizeExpr)
        return finder.found
    }

    private static func enclosingScaledMetricPropertyNames(
        for node: some SyntaxProtocol
    ) -> Set<String> {
        var names: Set<String> = []
        var current: Syntax? = node.parent
        while let parent = current {
            let memberBlock: MemberBlockSyntax?
            if let s = parent.as(StructDeclSyntax.self) {
                memberBlock = s.memberBlock
            } else if let c = parent.as(ClassDeclSyntax.self) {
                memberBlock = c.memberBlock
            } else if let a = parent.as(ActorDeclSyntax.self) {
                memberBlock = a.memberBlock
            } else {
                memberBlock = nil
            }

            if let members = memberBlock?.members {
                for item in members {
                    guard let varDecl = item.decl.as(VariableDeclSyntax.self) else { continue }
                    let hasScaledMetric = varDecl.attributes.contains { attrElement in
                        guard let attr = attrElement.as(AttributeSyntax.self) else { return false }
                        let attrName = attr.attributeName.trimmedDescription
                        return attrName == "ScaledMetric" || attrName == "SwiftUI.ScaledMetric"
                    }
                    guard hasScaledMetric else { continue }
                    for binding in varDecl.bindings {
                        if let ident = binding.pattern.as(IdentifierPatternSyntax.self) {
                            names.insert(ident.identifier.text)
                        }
                    }
                }
            }
            current = parent.parent
        }
        return names
    }
}
