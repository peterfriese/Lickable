import Foundation
import SwiftSyntax

public enum SyntaxHelpers {
    public static func calleeName(of call: FunctionCallExprSyntax) -> String? {
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            return member.declName.baseName.text
        }
        if let decl = call.calledExpression.as(DeclReferenceExprSyntax.self) {
            return decl.baseName.text
        }
        if let generic = call.calledExpression.as(GenericSpecializationExprSyntax.self) {
            if let decl = generic.expression.as(DeclReferenceExprSyntax.self) {
                return decl.baseName.text
            }
            if let member = generic.expression.as(MemberAccessExprSyntax.self) {
                return member.declName.baseName.text
            }
        }
        return nil
    }

    public static func enclosingCallNames(for node: some SyntaxProtocol) -> [String] {
        var names: [String] = []
        var child: Syntax = Syntax(node)
        while let parent = child.parent {
            if let call = parent.as(FunctionCallExprSyntax.self),
               call.calledExpression.id != child.id,
               let name = calleeName(of: call) {
                names.append(name)
            }
            child = parent
        }
        return names
    }

    public static func isInsideCall(_ targetNames: Set<String>, node: some SyntaxProtocol) -> Bool {
        enclosingCallNames(for: node).contains { targetNames.contains($0) }
    }

    public static func isInsideViewStruct(node: some SyntaxProtocol) -> Bool {
        var current: Syntax? = node.parent
        while let parent = current {
            if let structDecl = parent.as(StructDeclSyntax.self) {
                let inherited = structDecl.inheritanceClause?.inheritedTypes.map {
                    $0.type.trimmedDescription
                } ?? []
                if inherited.contains(where: { $0 == "View" || $0.hasSuffix(".View") || $0 == "ViewModifier" }) {
                    return true
                }
            }
            current = parent.parent
        }
        return false
    }

    /// Walks up the fluent modifier chain attached to `node` (e.g., `Button { ... }.buttonStyle(.plain).contentShape(...)`)
    /// and returns all chained modifier call names both below and above `node` on the same expression chain.
    public static func chainedModifierNames(around node: some SyntaxProtocol) -> Set<String> {
        var names: Set<String> = []

        // Walk upward through MemberAccessExprSyntax -> FunctionCallExprSyntax chains
        var current: Syntax? = node.parent
        while let parent = current {
            if let member = parent.as(MemberAccessExprSyntax.self),
               let parentCall = member.parent?.as(FunctionCallExprSyntax.self),
               parentCall.calledExpression.id == member.id {
                names.insert(member.declName.baseName.text)
                current = parentCall.parent
            } else if let call = parent.as(FunctionCallExprSyntax.self),
                      let name = calleeName(of: call) {
                // Only keep walking if `current` was the base of a member access
                if let member = call.calledExpression.as(MemberAccessExprSyntax.self),
                   let base = member.base,
                   base.id == node.id {
                    names.insert(name)
                    current = call.parent
                } else {
                    break
                }
            } else {
                break
            }
        }

        // Walk downward through base expressions of fluent calls
        if let call = node.as(FunctionCallExprSyntax.self) {
            var baseExpr: ExprSyntax? = call.calledExpression.as(MemberAccessExprSyntax.self)?.base
            while let base = baseExpr {
                if let baseCall = base.as(FunctionCallExprSyntax.self) {
                    if let name = calleeName(of: baseCall) {
                        names.insert(name)
                    }
                    baseExpr = baseCall.calledExpression.as(MemberAccessExprSyntax.self)?.base
                } else {
                    break
                }
            }
        }

        return names
    }

    public static func stringLiteralValue(of expr: ExprSyntax) -> String? {
        guard let str = expr.as(StringLiteralExprSyntax.self) else { return nil }
        var pieces: [String] = []
        for segment in str.segments {
            if let text = segment.as(StringSegmentSyntax.self) {
                pieces.append(text.content.text)
            } else {
                return nil
            }
        }
        return pieces.joined()
    }

    public static func hasStringInterpolation(in expr: ExprSyntax) -> Bool {
        guard let str = expr.as(StringLiteralExprSyntax.self) else { return false }
        return str.segments.contains { $0.is(ExpressionSegmentSyntax.self) }
    }

    public static func argument(labeled label: String?, in call: FunctionCallExprSyntax) -> ExprSyntax? {
        for arg in call.arguments {
            if arg.label?.text == label {
                return arg.expression
            }
        }
        return nil
    }

    public static func hasArgument(labeled label: String, in call: FunctionCallExprSyntax) -> Bool {
        call.arguments.contains { $0.label?.text == label }
    }

    public static func integerOrDoubleValue(of expr: ExprSyntax) -> Double? {
        let trimmed = expr.trimmedDescription
        if let val = Double(trimmed) {
            return val
        }
        if let prefix = expr.as(PrefixOperatorExprSyntax.self),
           prefix.operator.text == "-",
           let val = Double(prefix.expression.trimmedDescription) {
            return -val
        }
        return nil
    }

    public static func previewLineRanges(
        in tree: SourceFileSyntax,
        converter: SourceLocationConverter
    ) -> [ClosedRange<Int>] {
        final class PreviewCollector: SyntaxVisitor {
            let converter: SourceLocationConverter
            var ranges: [ClosedRange<Int>] = []

            init(converter: SourceLocationConverter) {
                self.converter = converter
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind {
                if node.macroName.text == "Preview" {
                    record(node)
                    return .skipChildren
                }
                return .visitChildren
            }

            override func visit(_ node: MacroExpansionDeclSyntax) -> SyntaxVisitorContinueKind {
                if node.macroName.text == "Preview" {
                    record(node)
                    return .skipChildren
                }
                return .visitChildren
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                let inheritsPreview = node.inheritanceClause?.inheritedTypes.contains {
                    $0.type.trimmedDescription.contains("PreviewProvider")
                } ?? false
                if inheritsPreview {
                    record(node)
                    return .skipChildren
                }
                return .visitChildren
            }

            private func record(_ node: some SyntaxProtocol) {
                let start = converter.location(for: node.positionAfterSkippingLeadingTrivia).line
                let end = converter.location(for: node.endPositionBeforeTrailingTrivia).line
                if start <= end {
                    ranges.append(start...end)
                }
            }
        }

        let collector = PreviewCollector(converter: converter)
        collector.walk(tree)
        return collector.ranges
    }

    public static func containsDescendantCall(
        named targetNames: Set<String>,
        in node: some SyntaxProtocol
    ) -> Bool {
        let finder = DescendantCallFinder(targetNames: targetNames)
        finder.walk(node)
        return finder.found
    }

    public static func countDescendantCalls(
        named targetName: String,
        in node: some SyntaxProtocol
    ) -> Int {
        let counter = DescendantCallCounter(targetName: targetName)
        counter.walk(node)
        return counter.count
    }

    public static func containsMemberIdentifier(
        named targetName: String,
        in node: some SyntaxProtocol
    ) -> Bool {
        let finder = MemberIdentifierFinder(targetName: targetName)
        finder.walk(node)
        return finder.found
    }
}

private final class DescendantCallFinder: SyntaxVisitor {
    let targetNames: Set<String>
    var found = false

    init(targetNames: Set<String>) {
        self.targetNames = targetNames
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if found { return .skipChildren }
        if let name = SyntaxHelpers.calleeName(of: node), targetNames.contains(name) {
            found = true
            return .skipChildren
        }
        return .visitChildren
    }
}

private final class DescendantCallCounter: SyntaxVisitor {
    let targetName: String
    var count = 0

    init(targetName: String) {
        self.targetName = targetName
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
        if SyntaxHelpers.calleeName(of: node) == targetName {
            count += 1
        }
        return .visitChildren
    }
}

private final class MemberIdentifierFinder: SyntaxVisitor {
    let targetName: String
    var found = false

    init(targetName: String) {
        self.targetName = targetName
        super.init(viewMode: .sourceAccurate)
    }

    override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
        if found { return .skipChildren }
        if node.declName.baseName.text == targetName {
            found = true
            return .skipChildren
        }
        return .visitChildren
    }

    override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
        if found { return .skipChildren }
        if node.baseName.text == targetName {
            found = true
            return .skipChildren
        }
        return .visitChildren
    }
}
