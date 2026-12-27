import SwiftSyntax

public struct MissingReduceMotionFallbackRule: LickableRule {
    public let id = "LK-X03"
    public let name = "Spatial transition without Reduce Motion parity"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "motion")
    public let summary = "Views using spatial transitions (`.move`, `.slide`, `.scale`, `.offset`, `.push`) or animated spatial transforms (`.offset`, `.scaleEffect`, `.rotationEffect`, `.matchedGeometryEffect`) should read `@Environment(\\.accessibilityReduceMotion)` and provide a cross-dissolve/instant fallback."
    public let fix = "Read `@Environment(\\.accessibilityReduceMotion) private var reduceMotion` and fall back to `.opacity` or instant/nil animations when enabled."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: MissingReduceMotionFallbackRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MissingReduceMotionFallbackRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                guard MissingReduceMotionFallbackRule.isViewOrModifierStruct(node) else {
                    return .visitChildren
                }

                let analyzer = MotionAnalyzer(rootID: node.id)
                analyzer.walk(node)

                guard !analyzer.checksReduceMotion else {
                    return .visitChildren
                }

                var candidates = analyzer.spatialTransitions
                if analyzer.hasActiveAnimation {
                    candidates.append(contentsOf: analyzer.spatialModifiers)
                }

                for candidate in candidates {
                    if let finding = context.makeFinding(rule: rule, node: candidate) {
                        findings.append(finding)
                        break
                    }
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }

    private static func isViewOrModifierStruct(_ node: StructDeclSyntax) -> Bool {
        node.inheritanceClause?.inheritedTypes.contains {
            let typeName = $0.type.trimmedDescription
            return typeName == "View"
                || typeName.hasSuffix(".View")
                || typeName == "ViewModifier"
                || typeName.hasSuffix(".ViewModifier")
        } ?? false
    }

    private final class MotionAnalyzer: SyntaxVisitor {
        private static let reduceMotionIdentifiers: Set<String> = [
            "accessibilityReduceMotion",
            "isReduceMotionEnabled",
            "accessibilityDisplayShouldReduceMotion",
        ]

        private static let reduceMotionPropertyNames: Set<String> = [
            "reduceMotion",
            "prefersReducedMotion",
            "isReduceMotionEnabled",
        ]

        let rootID: SyntaxIdentifier
        var checksReduceMotion = false
        var hasActiveAnimation = false
        var spatialTransitions: [FunctionCallExprSyntax] = []
        var spatialModifiers: [FunctionCallExprSyntax] = []

        init(rootID: SyntaxIdentifier) {
            self.rootID = rootID
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
            node.id == rootID ? .visitChildren : .skipChildren
        }

        override func visit(_ node: ClassDeclSyntax) -> SyntaxVisitorContinueKind {
            .skipChildren
        }

        override func visit(_ node: EnumDeclSyntax) -> SyntaxVisitorContinueKind {
            .skipChildren
        }

        override func visit(_ node: ActorDeclSyntax) -> SyntaxVisitorContinueKind {
            .skipChildren
        }

        override func visit(_ node: KeyPathPropertyComponentSyntax) -> SyntaxVisitorContinueKind {
            if Self.reduceMotionIdentifiers.contains(node.declName.baseName.text) {
                checksReduceMotion = true
            }
            return .visitChildren
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if Self.reduceMotionIdentifiers.contains(node.declName.baseName.text) {
                checksReduceMotion = true
            }
            return .visitChildren
        }

        override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
            if Self.reduceMotionIdentifiers.contains(node.baseName.text) {
                checksReduceMotion = true
            }
            return .visitChildren
        }

        override func visit(_ node: VariableDeclSyntax) -> SyntaxVisitorContinueKind {
            for binding in node.bindings {
                if let ident = binding.pattern.as(IdentifierPatternSyntax.self),
                   Self.reduceMotionPropertyNames.contains(ident.identifier.text) {
                    checksReduceMotion = true
                }
            }
            return .visitChildren
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            if MissingReduceMotionFallbackRule.isSpatialTransitionCall(node) {
                spatialTransitions.append(node)
            }
            if MissingReduceMotionFallbackRule.isActiveAnimationCall(node) {
                hasActiveAnimation = true
            }
            if MissingReduceMotionFallbackRule.isSpatialGeometryModifier(node) {
                spatialModifiers.append(node)
            }
            return .visitChildren
        }
    }

    private static func isSpatialTransitionCall(_ node: FunctionCallExprSyntax) -> Bool {
        guard let member = node.calledExpression.as(MemberAccessExprSyntax.self),
              member.declName.baseName.text == "transition",
              let firstArg = node.arguments.first,
              firstArg.label == nil else {
            return false
        }
        let finder = SpatialTransitionFinder()
        finder.walk(firstArg.expression)
        return finder.found
    }

    private final class SpatialTransitionFinder: SyntaxVisitor {
        private static let spatialMembers: Set<String> = [
            "move", "slide", "scale", "offset", "push",
        ]
        private static let spatialTypes: Set<String> = [
            "MoveTransition", "SlideTransition", "ScaleTransition", "PushTransition",
        ]

        var found = false

        init() {
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            if Self.spatialMembers.contains(node.declName.baseName.text) {
                found = true
                return .skipChildren
            }
            return .visitChildren
        }

        override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            if Self.spatialTypes.contains(node.baseName.text) {
                found = true
                return .skipChildren
            }
            return .visitChildren
        }
    }

    private static func isActiveAnimationCall(_ node: FunctionCallExprSyntax) -> Bool {
        if isSwiftUICall(named: "withAnimation", node: node) {
            if let animArg = node.arguments.first(where: { $0.label == nil })?.expression {
                return !isDisabledAnimationExpression(animArg)
            }
            return true
        }

        if isSwiftUICall(named: "PhaseAnimator", node: node)
            || isSwiftUICall(named: "KeyframeAnimator", node: node) {
            return true
        }

        if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
           member.declName.baseName.text == "animation",
           let firstArg = node.arguments.first,
           firstArg.label == nil {
            return !isDisabledAnimationExpression(firstArg.expression)
        }

        return false
    }

    private static func isSwiftUICall(named name: String, node: FunctionCallExprSyntax) -> Bool {
        if let decl = node.calledExpression.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text == name
        }
        if let member = node.calledExpression.as(MemberAccessExprSyntax.self) {
            let base = member.base?.trimmedDescription
            return member.declName.baseName.text == name && (base == nil || base == "SwiftUI")
        }
        if let generic = node.calledExpression.as(GenericSpecializationExprSyntax.self) {
            if let decl = generic.expression.as(DeclReferenceExprSyntax.self) {
                return decl.baseName.text == name
            }
            if let member = generic.expression.as(MemberAccessExprSyntax.self) {
                let base = member.base?.trimmedDescription
                return member.declName.baseName.text == name && (base == nil || base == "SwiftUI")
            }
        }
        return false
    }

    private static func isDisabledAnimationExpression(_ expr: ExprSyntax) -> Bool {
        let unwrapped = unwrapParentheses(expr)
        if unwrapped.is(NilLiteralExprSyntax.self) {
            return true
        }
        if let member = unwrapped.as(MemberAccessExprSyntax.self),
           member.declName.baseName.text == "none" {
            let base = member.base?.trimmedDescription
            return base == nil || base == "Animation" || base == "SwiftUI.Animation" || base == "Optional"
        }
        return false
    }

    private static func isSpatialGeometryModifier(_ node: FunctionCallExprSyntax) -> Bool {
        guard let member = node.calledExpression.as(MemberAccessExprSyntax.self),
              member.base != nil else {
            return false
        }

        switch member.declName.baseName.text {
        case "matchedGeometryEffect":
            return SyntaxHelpers.hasArgument(labeled: "id", in: node)
                && SyntaxHelpers.hasArgument(labeled: "in", in: node)

        case "offset":
            guard !node.arguments.isEmpty else { return false }
            let allowedLabels: Set<String> = ["x", "y", "z"]
            guard node.arguments.allSatisfy({ arg in
                guard let label = arg.label?.text else { return true }
                return allowedLabels.contains(label)
            }) else {
                return false
            }
            return node.arguments.contains { !isStaticConstantExpression($0.expression) }

        case "scaleEffect":
            guard !node.arguments.isEmpty else { return false }
            let allowedLabels: Set<String> = ["x", "y", "anchor"]
            guard node.arguments.allSatisfy({ arg in
                guard let label = arg.label?.text else { return true }
                return allowedLabels.contains(label)
            }) else {
                return false
            }
            return node.arguments.contains { arg in
                arg.label?.text != "anchor" && !isStaticConstantExpression(arg.expression)
            }

        case "rotationEffect":
            guard !node.arguments.isEmpty else { return false }
            let allowedLabels: Set<String> = ["anchor"]
            guard node.arguments.allSatisfy({ arg in
                guard let label = arg.label?.text else { return true }
                return allowedLabels.contains(label)
            }) else {
                return false
            }
            return node.arguments.contains { arg in
                arg.label?.text != "anchor" && !isStaticConstantExpression(arg.expression)
            }

        case "rotation3DEffect":
            guard !node.arguments.isEmpty else { return false }
            let allowedLabels: Set<String> = ["axis", "anchor", "anchorZ", "perspective"]
            guard node.arguments.allSatisfy({ arg in
                guard let label = arg.label?.text else { return true }
                return allowedLabels.contains(label)
            }) else {
                return false
            }
            return node.arguments.contains { arg in
                arg.label?.text != "anchor" && !isStaticConstantExpression(arg.expression)
            }

        default:
            return false
        }
    }

    private static func unwrapParentheses(_ expr: ExprSyntax) -> ExprSyntax {
        var current = expr
        while let tuple = current.as(TupleExprSyntax.self),
              tuple.elements.count == 1,
              let only = tuple.elements.first,
              only.label == nil {
            current = only.expression
        }
        return current
    }

    private static func isStaticConstantExpression(_ expr: ExprSyntax) -> Bool {
        let unwrapped = unwrapParentheses(expr)

        if unwrapped.is(IntegerLiteralExprSyntax.self)
            || unwrapped.is(FloatLiteralExprSyntax.self)
            || unwrapped.is(BooleanLiteralExprSyntax.self)
            || unwrapped.is(NilLiteralExprSyntax.self) {
            return true
        }

        if let prefix = unwrapped.as(PrefixOperatorExprSyntax.self) {
            let op = prefix.operator.text
            return (op == "-" || op == "+") && isStaticConstantExpression(prefix.expression)
        }

        if let tuple = unwrapped.as(TupleExprSyntax.self) {
            return !tuple.elements.isEmpty
                && tuple.elements.allSatisfy { isStaticConstantExpression($0.expression) }
        }

        if let sequence = unwrapped.as(SequenceExprSyntax.self) {
            let arithmeticOps: Set<String> = ["+", "-", "*", "/"]
            return sequence.elements.allSatisfy { element in
                if let op = element.as(BinaryOperatorExprSyntax.self) {
                    return arithmeticOps.contains(op.operator.text)
                }
                return isStaticConstantExpression(element)
            }
        }

        if let member = unwrapped.as(MemberAccessExprSyntax.self) {
            let name = member.declName.baseName.text
            let base = member.base?.trimmedDescription
            let staticGeometryConstants: Set<String> = ["zero", "pi", "infinity"]
            let staticAnchors: Set<String> = [
                "center", "top", "bottom", "leading", "trailing",
                "topLeading", "topTrailing", "bottomLeading", "bottomTrailing",
            ]
            if staticGeometryConstants.contains(name) {
                return base == nil
                    || base == "CGSize"
                    || base == "CGPoint"
                    || base == "CGFloat"
                    || base == "Double"
                    || base == "Float"
                    || base == "Angle"
            }
            if staticAnchors.contains(name) {
                return base == nil || base == "UnitPoint"
            }
            return false
        }

        if let call = unwrapped.as(FunctionCallExprSyntax.self),
           call.trailingClosure == nil,
           call.additionalTrailingClosures.isEmpty {
            let staticValueConstructors: Set<String> = [
                "CGSize", "CGPoint", "CGFloat", "Double", "Float", "Int",
                "Angle", "degrees", "radians", "UnitPoint",
            ]
            if let callee = SyntaxHelpers.calleeName(of: call),
               staticValueConstructors.contains(callee) {
                return call.arguments.allSatisfy { isStaticConstantExpression($0.expression) }
            }
        }

        return false
    }
}
