import SwiftSyntax

public struct CenteredMediaRowRule: LickableRule {
    public let id = "LK-T01"
    public let name = "Vertically centered HStack on multi-line media row"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .info
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "lists-and-tables")
    public let summary = "Default-centered `HStack` rows with leading `Image`/`AsyncImage` and a multi-line `VStack` drift awkwardly as titles wrap at Large/AX Dynamic Type."
    public let fix = "Use `HStack(alignment: .top, spacing: ...)` so thumbnails and leading artwork stay anchored to the title line."

    private static let horizontalStackCalls: Set<String> = [
        "HStack", "HStackLayout",
    ]

    private static let verticalStackCalls: Set<String> = [
        "VStack", "VStackLayout",
    ]

    private static let directMediaCalls: Set<String> = [
        "Image", "AsyncImage",
    ]

    private static let artworkContainerShapes: Set<String> = [
        "Circle", "RoundedRectangle", "Rectangle", "Capsule", "Ellipse", "Color",
    ]

    private static let exemptAncestors: Set<String> = [
        "ToolbarItem", "ToolbarItemGroup", "toolbar",
    ]

    private static let nonRowLayoutContainers: Set<String> = [
        "List", "ScrollView", "Form", "Table",
        "NavigationStack", "NavigationSplitView", "TabView",
        "LazyVGrid", "LazyHGrid", "LazyVStack", "LazyHStack",
        "GeometryReader",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: CenteredMediaRowRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: CenteredMediaRowRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard let callee = SyntaxHelpers.calleeName(of: node),
                      CenteredMediaRowRule.horizontalStackCalls.contains(callee),
                      let closure = CenteredMediaRowRule.contentClosure(of: node) else {
                    return .visitChildren
                }

                if SyntaxHelpers.isInsideCall(CenteredMediaRowRule.exemptAncestors, node: node) {
                    return .visitChildren
                }

                // Default HStack alignment is .center; exempt any explicit non-center alignment
                // (e.g., .top, .firstTextBaseline, .lastTextBaseline, .bottom, custom guides).
                if let alignExpr = SyntaxHelpers.argument(labeled: "alignment", in: node),
                   !CenteredMediaRowRule.isCenteredAlignment(alignExpr) {
                    return .visitChildren
                }

                // Skip multi-pane container layouts (e.g. HStack hosting a List or ScrollView);
                // still visit children so rows inside those containers are checked.
                if SyntaxHelpers.containsDescendantCall(
                    named: CenteredMediaRowRule.nonRowLayoutContainers,
                    in: closure
                ) {
                    return .visitChildren
                }

                if CenteredMediaRowRule.hasCenteredLeadingMediaRow(in: closure.statements),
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

    private enum RowChildKind {
        case leadingMedia
        case multiLineTextStack
        case spacer
        case other
    }

    private static func contentClosure(of call: FunctionCallExprSyntax) -> ClosureExprSyntax? {
        if let trailing = call.trailingClosure {
            return trailing
        }
        if let contentArg = SyntaxHelpers.argument(labeled: "content", in: call) {
            return unwrapParens(contentArg).as(ClosureExprSyntax.self)
        }
        return nil
    }

    private static func isCenteredAlignment(_ expr: ExprSyntax) -> Bool {
        let unwrapped = unwrapParens(expr)
        guard let member = unwrapped.as(MemberAccessExprSyntax.self),
              member.declName.baseName.text == "center" else {
            return false
        }
        guard let base = member.base else {
            return true
        }
        let baseText = base.trimmedDescription
        return baseText == "VerticalAlignment" || baseText.hasSuffix(".VerticalAlignment")
    }

    private static func hasCenteredLeadingMediaRow(in statements: CodeBlockItemListSyntax) -> Bool {
        let children = collectDirectRowChildren(from: statements)
        var seenLeadingMedia = false

        for child in children {
            switch child {
            case .leadingMedia:
                seenLeadingMedia = true
            case .multiLineTextStack:
                if seenLeadingMedia {
                    return true
                }
            case .spacer:
                // A Spacer between leading media and a right-aligned text stack represents
                // a split summary bar rather than an adjacent media + text row.
                seenLeadingMedia = false
            case .other:
                break
            }
        }

        // Also detect a complete media + text row placed inside a conditional branch directly in the HStack.
        for item in statements {
            guard let expr = statementExpr(from: item) else { continue }
            if conditionalContainsCompleteRow(unwrapParens(expr)) {
                return true
            }
        }

        return false
    }

    private static func conditionalContainsCompleteRow(_ expr: ExprSyntax) -> Bool {
        if let ifExpr = expr.as(IfExprSyntax.self) {
            if hasCenteredLeadingMediaRow(in: ifExpr.body.statements) {
                return true
            }
            if let elseBody = ifExpr.elseBody {
                switch elseBody {
                case .codeBlock(let block):
                    return hasCenteredLeadingMediaRow(in: block.statements)
                case .ifExpr(let nestedIf):
                    return conditionalContainsCompleteRow(ExprSyntax(nestedIf))
                }
            }
            return false
        }

        if let switchExpr = expr.as(SwitchExprSyntax.self) {
            for caseItem in switchExpr.cases {
                if let switchCase = caseItem.as(SwitchCaseSyntax.self),
                   hasCenteredLeadingMediaRow(in: switchCase.statements) {
                    return true
                }
            }
            return false
        }

        return false
    }

    private static func collectDirectRowChildren(from statements: CodeBlockItemListSyntax) -> [RowChildKind] {
        var kinds: [RowChildKind] = []
        for item in statements {
            guard let rawExpr = statementExpr(from: item) else { continue }
            collectDirectRowChildren(from: unwrapParens(rawExpr), into: &kinds)
        }
        return kinds
    }

    private static func collectDirectRowChildren(from expr: ExprSyntax, into kinds: inout [RowChildKind]) {
        if let ifExpr = expr.as(IfExprSyntax.self) {
            let branches = collectIfBranches(ifExpr)
            if let kind = classifyConditionalChild(branches) {
                kinds.append(kind)
            }
            return
        }

        if let switchExpr = expr.as(SwitchExprSyntax.self) {
            let branches = switchExpr.cases.compactMap { $0.as(SwitchCaseSyntax.self)?.statements }
            if let kind = classifyConditionalChild(branches) {
                kinds.append(kind)
            }
            return
        }

        let (rootExpr, modifiers) = unwrapModifierChain(expr)
        let rootCall = rootExpr.as(FunctionCallExprSyntax.self)
        let rootName = rootCall.flatMap { SyntaxHelpers.calleeName(of: $0) }

        if rootName == "Group",
           let groupCall = rootCall,
           let groupClosure = contentClosure(of: groupCall) {
            kinds.append(contentsOf: collectDirectRowChildren(from: groupClosure.statements))
            return
        }

        if rootName == "Spacer" {
            kinds.append(.spacer)
            return
        }

        if isLeadingMediaExpression(rootExpr: rootExpr, rootCall: rootCall, rootName: rootName, modifiers: modifiers) {
            kinds.append(.leadingMedia)
            return
        }

        if isMultiLineTextStack(rootCall: rootCall, rootName: rootName) {
            kinds.append(.multiLineTextStack)
            return
        }

        kinds.append(.other)
    }

    private static func classifyConditionalChild(_ branches: [CodeBlockItemListSyntax]) -> RowChildKind? {
        var hasMedia = false
        var hasMultiLineText = false

        for branch in branches {
            let branchKinds = collectDirectRowChildren(from: branch)
            if branchKinds.contains(.leadingMedia) && !branchKinds.contains(.multiLineTextStack) {
                hasMedia = true
            }
            if branchKinds.contains(.multiLineTextStack) {
                hasMultiLineText = true
            }
        }

        if hasMultiLineText && !hasMedia {
            return .multiLineTextStack
        }
        if hasMedia && !hasMultiLineText {
            return .leadingMedia
        }
        return nil
    }

    private static func isLeadingMediaExpression(
        rootExpr: ExprSyntax,
        rootCall: FunctionCallExprSyntax?,
        rootName: String?,
        modifiers: [FunctionCallExprSyntax]
    ) -> Bool {
        if let name = rootName, directMediaCalls.contains(name) {
            return true
        }

        if rootName == "ZStack",
           let call = rootCall,
           let closure = contentClosure(of: call),
           SyntaxHelpers.containsDescendantCall(named: directMediaCalls, in: closure),
           !SyntaxHelpers.containsDescendantCall(named: verticalStackCalls, in: closure),
           SyntaxHelpers.countDescendantCalls(named: "Text", in: closure) < 2 {
            return true
        }

        // Shape or Color placeholder with an Image/AsyncImage overlay (e.g. avatar/icon badge).
        let isShapeBase: Bool
        if let name = rootName, artworkContainerShapes.contains(name) {
            isShapeBase = true
        } else if let member = rootExpr.as(MemberAccessExprSyntax.self),
                  let baseText = member.base?.trimmedDescription,
                  baseText == "Color" || baseText.hasSuffix(".Color") {
            isShapeBase = true
        } else {
            isShapeBase = false
        }

        if isShapeBase {
            for modifier in modifiers {
                guard let modName = SyntaxHelpers.calleeName(of: modifier),
                      modName == "overlay" || modName == "background" else {
                    continue
                }
                if SyntaxHelpers.containsDescendantCall(named: directMediaCalls, in: modifier),
                   !SyntaxHelpers.containsDescendantCall(named: verticalStackCalls, in: modifier),
                   SyntaxHelpers.countDescendantCalls(named: "Text", in: modifier) < 2 {
                    return true
                }
            }
        }

        return false
    }

    private static func isMultiLineTextStack(
        rootCall: FunctionCallExprSyntax?,
        rootName: String?
    ) -> Bool {
        guard let name = rootName,
              verticalStackCalls.contains(name),
              let call = rootCall,
              let closure = contentClosure(of: call) else {
            return false
        }
        return verticalTextLineCount(in: closure.statements) >= 2
    }

    private static func verticalTextLineCount(in statements: CodeBlockItemListSyntax) -> Int {
        var total = 0
        for item in statements {
            guard let rawExpr = statementExpr(from: item) else { continue }
            total += verticalTextLineCount(for: unwrapParens(rawExpr))
        }
        return total
    }

    private static func verticalTextLineCount(for expr: ExprSyntax) -> Int {
        if let ifExpr = expr.as(IfExprSyntax.self) {
            let branches = collectIfBranches(ifExpr)
            return branches.map { verticalTextLineCount(in: $0) }.max() ?? 0
        }

        if let switchExpr = expr.as(SwitchExprSyntax.self) {
            return switchExpr.cases
                .compactMap { $0.as(SwitchCaseSyntax.self)?.statements }
                .map { verticalTextLineCount(in: $0) }
                .max() ?? 0
        }

        let (rootExpr, _) = unwrapModifierChain(expr)
        if let rootCall = rootExpr.as(FunctionCallExprSyntax.self),
           let rootName = SyntaxHelpers.calleeName(of: rootCall) {
            if (rootName == "Group" || verticalStackCalls.contains(rootName)),
               let closure = contentClosure(of: rootCall) {
                return verticalTextLineCount(in: closure.statements)
            }
        }

        return SyntaxHelpers.containsDescendantCall(named: ["Text", "Label"], in: expr) ? 1 : 0
    }

    private static func collectIfBranches(_ ifExpr: IfExprSyntax) -> [CodeBlockItemListSyntax] {
        var branches: [CodeBlockItemListSyntax] = [ifExpr.body.statements]
        var currentElse = ifExpr.elseBody
        while let elseBody = currentElse {
            switch elseBody {
            case .codeBlock(let block):
                branches.append(block.statements)
                currentElse = nil
            case .ifExpr(let nestedIf):
                branches.append(nestedIf.body.statements)
                currentElse = nestedIf.elseBody
            }
        }
        return branches
    }

    private static func unwrapModifierChain(_ expr: ExprSyntax) -> (ExprSyntax, [FunctionCallExprSyntax]) {
        var current = unwrapParens(expr)
        var modifiers: [FunctionCallExprSyntax] = []

        while let call = current.as(FunctionCallExprSyntax.self),
              let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              let base = member.base {
            let baseText = base.trimmedDescription
            if baseText == "self" || baseText == "Self" {
                break
            }
            // Only peel lowercase modifier methods so module-qualified initializers like
            // `SwiftUI.Image(...)` stay intact as the root view call.
            guard let firstChar = member.declName.baseName.text.first, firstChar.isLowercase else {
                break
            }
            modifiers.append(call)
            current = unwrapParens(base)
        }

        return (current, modifiers)
    }

    private static func unwrapParens(_ expr: ExprSyntax) -> ExprSyntax {
        var current = expr
        while let tuple = current.as(TupleExprSyntax.self),
              tuple.elements.count == 1,
              let only = tuple.elements.first,
              only.label == nil {
            current = only.expression
        }
        return current
    }

    private static func statementExpr(from item: CodeBlockItemSyntax) -> ExprSyntax? {
        switch item.item {
        case .expr(let expr):
            return expr
        case .stmt(let stmt):
            return stmt.as(ExpressionStmtSyntax.self)?.expression
        case .decl:
            return nil
        }
    }
}
