import SwiftSyntax

public struct DuoUnconstrainedProseRule: LickableRule {
    public let id = "LK-D01"
    public let name = "Unconstrained long-form ScrollView width on unfolded canvas"
    public let lickID: LickID = .iphoneDuo
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .info
    public let applicability = RuleApplicability(requiresIPhoneDuo: true)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "swiftui-iphone-duo")
    public let summary = "Full-width single-column editorial/reading `ScrollView` content stretches past optimal 65–75ch line lengths on unfolded iPhone Duo and regular-width iPad canvases."
    public let fix = "Constrain reading/detail prose containers with a readable `.frame(maxWidth: 680)` centered on wide canvases, or adopt a two-column split layout."

    private static let editorialViewNameHints: [String] = [
        "detail", "article", "reader", "post", "story", "essay", "document",
        "journal", "chapter", "transcript", "prose", "editorial", "blog", "readme",
    ]

    private static let proseIdentifiers: Set<String> = [
        "prose", "markdown", "markdowntext", "transcript", "essay",
        "paragraph", "paragraphs", "articlebody", "articletext",
        "postbody", "postcontent", "bodytext", "fulltext", "longtext",
        "storytext", "documenttext", "chaptertext", "editorial", "biography",
    ]

    private static let proseMemberNames: Set<String> = [
        "body", "content", "text", "markdown", "prose", "transcript",
    ]

    private static let proseBaseHints: [String] = [
        "article", "post", "story", "essay", "document", "chapter",
        "entry", "note", "journal", "book", "paper", "guide", "editorial",
        "transcript", "reader",
    ]

    private static let multiColumnContainers: Set<String> = [
        "LazyVGrid", "Grid", "LazyHStack", "LazyHGrid", "Table",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: DuoUnconstrainedProseRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: DuoUnconstrainedProseRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "ScrollView",
                      let enclosingStruct = DuoUnconstrainedProseRule.enclosingViewStruct(for: node) else {
                    return .visitChildren
                }

                let structLine = context.location(of: enclosingStruct.name).line
                if context.isInlineIgnored(ruleID: rule.id, line: structLine) {
                    return .visitChildren
                }

                // Skip horizontal or 2D scroll views (carousels, strips, canvases).
                if node.arguments.contains(where: {
                    SyntaxHelpers.containsMemberIdentifier(named: "horizontal", in: $0.expression)
                }) {
                    return .visitChildren
                }

                guard let contentNode = DuoUnconstrainedProseRule.scrollContentNode(of: node) else {
                    return .visitChildren
                }

                if SyntaxHelpers.containsDescendantCall(
                    named: ["NavigationSplitView", "ArrangementView"],
                    in: enclosingStruct
                ) {
                    return .visitChildren
                }

                if DuoUnconstrainedProseRule.hasAncestorReadableWidthConstraint(
                    from: node,
                    stoppingAt: enclosingStruct
                ) {
                    return .visitChildren
                }

                // Signal 1: Any unconstrained long-form prose Text inside the vertical ScrollView.
                let proseTexts = DuoUnconstrainedProseRule.collectSingleColumnProseTexts(in: contentNode)
                if proseTexts.contains(where: {
                    !DuoUnconstrainedProseRule.hasAncestorReadableWidthConstraint(
                        from: $0,
                        stoppingAt: enclosingStruct
                    )
                }) {
                    if let finding = context.makeFinding(rule: rule, node: node) {
                        findings.append(finding)
                    }
                    return .skipChildren
                }

                // Signal 2: Editorial/reading View struct with an unconstrained single-column ScrollView.
                let lowerName = enclosingStruct.name.text.lowercased()
                let isEditorialView = DuoUnconstrainedProseRule.editorialViewNameHints.contains {
                    lowerName.contains($0)
                }
                if isEditorialView
                    && !SyntaxHelpers.containsDescendantCall(named: ["LazyVGrid", "Grid", "LazyHGrid", "Table"], in: contentNode)
                    && !DuoUnconstrainedProseRule.containsDescendantReadableWidthConstraint(in: contentNode) {
                    if let finding = context.makeFinding(rule: rule, node: node) {
                        findings.append(finding)
                    }
                    return .skipChildren
                }

                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }

    private static func enclosingViewStruct(for node: some SyntaxProtocol) -> StructDeclSyntax? {
        var current: Syntax? = node.parent
        while let parent = current {
            if let structDecl = parent.as(StructDeclSyntax.self) {
                let inherited = structDecl.inheritanceClause?.inheritedTypes.map {
                    $0.type.trimmedDescription
                } ?? []
                if inherited.contains(where: { $0 == "View" || $0.hasSuffix(".View") || $0 == "ViewModifier" }) {
                    return structDecl
                }
            }
            current = parent.parent
        }
        return nil
    }

    private static func scrollContentNode(of scrollView: FunctionCallExprSyntax) -> Syntax? {
        if let trailing = scrollView.trailingClosure {
            return Syntax(trailing)
        }
        if let contentArg = SyntaxHelpers.argument(labeled: "content", in: scrollView) {
            return Syntax(contentArg)
        }
        return nil
    }

    private static func hasAncestorReadableWidthConstraint(
        from node: some SyntaxProtocol,
        stoppingAt stopNode: StructDeclSyntax
    ) -> Bool {
        var child: Syntax = Syntax(node)
        while let parent = child.parent {
            if parent.id == stopNode.id {
                break
            }
            if let member = parent.as(MemberAccessExprSyntax.self),
               member.base?.id == child.id,
               let call = member.parent?.as(FunctionCallExprSyntax.self),
               call.calledExpression.id == member.id,
               isReadableWidthConstraint(call) {
                return true
            }
            child = parent
        }
        return false
    }

    private static func containsDescendantReadableWidthConstraint(in node: Syntax) -> Bool {
        final class ConstraintFinder: SyntaxVisitor {
            var found = false

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if found { return .skipChildren }
                if DuoUnconstrainedProseRule.isReadableWidthConstraint(node) {
                    found = true
                    return .skipChildren
                }
                return .visitChildren
            }
        }

        let finder = ConstraintFinder(viewMode: .sourceAccurate)
        finder.walk(node)
        return finder.found
    }

    private static func isReadableWidthConstraint(_ call: FunctionCallExprSyntax) -> Bool {
        guard let name = SyntaxHelpers.calleeName(of: call) else { return false }

        if name == "containerRelativeFrame" {
            if let axisArg = call.arguments.first?.expression {
                let hasVertical = SyntaxHelpers.containsMemberIdentifier(named: "vertical", in: axisArg)
                let hasHorizontal = SyntaxHelpers.containsMemberIdentifier(named: "horizontal", in: axisArg)
                if hasVertical && !hasHorizontal {
                    return false
                }
            }
            return true
        }

        if name == "frame" {
            if let maxWidth = SyntaxHelpers.argument(labeled: "maxWidth", in: call) {
                return isFiniteReadableWidthExpr(maxWidth)
            }
            return false
        }

        let lower = name.lowercased()
        return lower.contains("readablewidth") || lower.contains("readablecontent")
    }

    private static func isFiniteReadableWidthExpr(_ expr: ExprSyntax) -> Bool {
        if let ternary = expr.as(TernaryExprSyntax.self) {
            return isFiniteReadableWidthExpr(ternary.thenExpression)
                || isFiniteReadableWidthExpr(ternary.elseExpression)
        }
        if let member = expr.as(MemberAccessExprSyntax.self) {
            let memberName = member.declName.baseName.text
            if memberName == "infinity" || memberName == "greatestFiniteMagnitude" {
                return false
            }
        }
        let trimmed = expr.trimmedDescription
        if trimmed.contains("UIScreen") {
            return false
        }
        if let numeric = SyntaxHelpers.integerOrDoubleValue(of: expr) {
            return numeric >= 280 && numeric <= 900
        }
        return true
    }

    private static func collectSingleColumnProseTexts(in root: Syntax) -> [FunctionCallExprSyntax] {
        final class TextCollector: SyntaxVisitor {
            var proseTexts: [FunctionCallExprSyntax] = []

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if let name = SyntaxHelpers.calleeName(of: node),
                   DuoUnconstrainedProseRule.multiColumnContainers.contains(name) {
                    return .skipChildren
                }
                if DuoUnconstrainedProseRule.isProseTextCall(node) {
                    proseTexts.append(node)
                    return .skipChildren
                }
                return .visitChildren
            }
        }

        let collector = TextCollector(viewMode: .sourceAccurate)
        collector.walk(root)
        return collector.proseTexts
    }

    private static func isProseTextCall(_ call: FunctionCallExprSyntax) -> Bool {
        guard SyntaxHelpers.calleeName(of: call) == "Text",
              let firstArg = call.arguments.first else {
            return false
        }
        guard firstArg.label == nil || firstArg.label?.text == "verbatim" else {
            return false
        }

        if let stats = stringLiteralStats(of: firstArg.expression) {
            if stats.isMultiline && stats.characterCount >= 40 && stats.wordCount >= 6 {
                return true
            }
            if stats.characterCount >= 60 && stats.wordCount >= 8 {
                return true
            }
        }

        return isProseExpression(firstArg.expression)
    }

    private struct StringLiteralStats {
        let isMultiline: Bool
        let characterCount: Int
        let wordCount: Int
    }

    private static func stringLiteralStats(of expr: ExprSyntax) -> StringLiteralStats? {
        guard let str = expr.as(StringLiteralExprSyntax.self) else { return nil }
        let isMultiline = str.openingQuote.tokenKind == .multilineStringQuote
        var text = ""
        for segment in str.segments {
            if let piece = segment.as(StringSegmentSyntax.self) {
                text += piece.content.text
            } else {
                text += " "
            }
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = trimmed.split(whereSeparator: \.isWhitespace)
        return StringLiteralStats(
            isMultiline: isMultiline,
            characterCount: trimmed.count,
            wordCount: words.count
        )
    }

    private static func isProseExpression(_ expr: ExprSyntax) -> Bool {
        if let optional = expr.as(OptionalChainingExprSyntax.self) {
            return isProseExpression(optional.expression)
        }
        if let force = expr.as(ForceUnwrapExprSyntax.self) {
            return isProseExpression(force.expression)
        }
        if let call = expr.as(FunctionCallExprSyntax.self),
           let name = SyntaxHelpers.calleeName(of: call),
           name == "LocalizedStringKey" || name == "AttributedString",
           let first = call.arguments.first?.expression {
            if let stats = stringLiteralStats(of: first),
               stats.characterCount >= 60 && stats.wordCount >= 8 {
                return true
            }
            return isProseExpression(first)
        }
        if let decl = expr.as(DeclReferenceExprSyntax.self) {
            return proseIdentifiers.contains(decl.baseName.text.lowercased())
        }
        if let member = expr.as(MemberAccessExprSyntax.self) {
            let memberName = member.declName.baseName.text.lowercased()
            if proseIdentifiers.contains(memberName) {
                return true
            }
            if proseMemberNames.contains(memberName), let base = member.base {
                let lowerBase = base.trimmedDescription.lowercased()
                return proseBaseHints.contains { lowerBase.contains($0) }
            }
        }
        return false
    }
}
