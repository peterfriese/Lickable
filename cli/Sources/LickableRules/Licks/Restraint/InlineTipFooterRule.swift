import Foundation
import SwiftSyntax

public struct InlineTipFooterRule: LickableRule {
    public let id = "LK-R01"
    public let name = "Inline dismissible Tip footer chrome"
    public let lickID: LickID = .restraint
    public let category: RuleCategory = .restraint
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "onboarding")
    public let summary = "Inline `\"Tip: ...\"` helper footers or dismissible `\"Got it\"` banners inside lists/sections add unrequested chrome that violates the Cupertino Restraint Rule."
    public let fix = "Remove the inline tip footer and let standard Apple affordances speak for themselves (or use native `TipKit` sparingly if an unfamiliar power feature genuinely requires onboarding)."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: InlineTipFooterRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: InlineTipFooterRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                let name = SyntaxHelpers.calleeName(of: node)
                guard name == "Text" || name == "Label",
                      let firstArg = node.arguments.first?.expression,
                      let extracted = InlineTipFooterRule.extractStringContent(from: firstArg) else {
                    return .visitChildren
                }

                guard !InlineTipFooterRule.isInsideExemptContext(node),
                      InlineTipFooterRule.isInsideViewContext(node) else {
                    return .visitChildren
                }

                let trimmed = extracted.text.trimmingCharacters(in: .whitespacesAndNewlines)
                let lower = trimmed.lowercased()

                if InlineTipFooterRule.isCurrencyOrGratuityTip(lower: lower) {
                    return .visitChildren
                }

                if InlineTipFooterRule.isInlineTipCopy(
                    lower: lower,
                    hasInterpolation: extracted.hasInterpolation,
                    node: node
                ), let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }

    private static let viewContainers: Set<String> = [
        "List", "Section", "Form", "ScrollView",
        "VStack", "LazyVStack", "HStack", "LazyHStack", "ZStack",
        "Group", "GroupBox", "DisclosureGroup",
        "NavigationStack", "NavigationSplitView",
        "safeAreaInset", "overlay",
    ]

    private static let listLikeContainers: Set<String> = [
        "List", "Section", "Form",
    ]

    private static let bannerContainers: Set<String> = [
        "HStack", "VStack", "LazyVStack", "LazyHStack", "ZStack",
        "Group", "GroupBox", "Section", "safeAreaInset", "overlay",
    ]

    private static let broadBoundaryContainers: Set<String> = [
        "List", "Form", "ScrollView", "NavigationStack", "NavigationSplitView", "TabView",
    ]

    private static let nonBannerNestedCalls: Set<String> = [
        "alert", "confirmationDialog", "sheet", "fullScreenCover",
        "popover", "toolbar", "ForEach",
        "List", "Form", "NavigationStack", "NavigationSplitView", "TabView",
    ]

    private static let instructionalWords: Set<String> = [
        "swipe", "swiping",
        "tap", "tapping",
        "hold", "holding",
        "drag", "dragging",
        "press", "pressing",
        "pull", "pulling",
        "pinch", "pinching",
        "double", "dismiss",
        "toolbar", "sidebar",
        "shortcut", "shortcuts",
    ]

    private static let instructionalPhrases: [String] = [
        "got it",
        "long press",
        "long-press",
        "context menu",
    ]

    private static let gestureCoachingPhrases: [String] = [
        "swipe left",
        "swipe right",
        "swipe to ",
        "long press",
        "long-press",
        "tap and hold",
        "press and hold",
        "pull down to",
        "pull to refresh",
        "double-tap to",
        "double tap to",
    ]

    private static let gratuityTerms: Set<String> = [
        "included", "none", "custom", "optional", "gratuity", "service", "tax", "n/a", "free",
    ]

    private static let strictDismissButtonLabels: Set<String> = [
        "got it", "got it!", "hide tip", "dismiss tip", "don't show again", "do not show again",
    ]

    private static let tipDismissButtonLabels: Set<String> = [
        "got it", "got it!", "hide tip", "dismiss tip", "don't show again", "do not show again", "dismiss",
    ]

    private struct ExtractedString {
        let text: String
        let hasInterpolation: Bool
    }

    private static func extractStringContent(from expr: ExprSyntax) -> ExtractedString? {
        if let call = expr.as(FunctionCallExprSyntax.self),
           let callee = SyntaxHelpers.calleeName(of: call),
           callee == "LocalizedStringKey" || callee == "String",
           let inner = call.arguments.first?.expression {
            return extractStringContent(from: inner)
        }
        guard let str = expr.as(StringLiteralExprSyntax.self) else { return nil }
        var pieces: [String] = []
        var hasInterpolation = false
        for segment in str.segments {
            if let text = segment.as(StringSegmentSyntax.self) {
                pieces.append(text.content.text)
            } else {
                hasInterpolation = true
                pieces.append(" ")
            }
        }
        return ExtractedString(text: pieces.joined(), hasInterpolation: hasInterpolation)
    }

    private static func isInsideExemptContext(_ node: some SyntaxProtocol) -> Bool {
        if SyntaxHelpers.isInsideCall(["TipView", "popoverTip", "alert", "confirmationDialog"], node: node) {
            return true
        }
        var current: Syntax? = node.parent
        while let parent = current {
            if let inheritance = inheritanceClause(of: parent) {
                let inheritsTip = inheritance.inheritedTypes.contains { inherited in
                    let typeName = inherited.type.trimmedDescription
                    return typeName == "Tip" || typeName.hasSuffix(".Tip")
                }
                if inheritsTip {
                    return true
                }
            }
            current = parent.parent
        }
        return false
    }

    private static func inheritanceClause(of node: Syntax) -> InheritanceClauseSyntax? {
        if let s = node.as(StructDeclSyntax.self) { return s.inheritanceClause }
        if let c = node.as(ClassDeclSyntax.self) { return c.inheritanceClause }
        if let e = node.as(EnumDeclSyntax.self) { return e.inheritanceClause }
        if let a = node.as(ActorDeclSyntax.self) { return a.inheritanceClause }
        return nil
    }

    private static func isInsideViewContext(_ node: some SyntaxProtocol) -> Bool {
        if SyntaxHelpers.isInsideCall(viewContainers, node: node) {
            return true
        }
        if SyntaxHelpers.isInsideViewStruct(node: node) {
            return true
        }
        var current: Syntax? = node.parent
        while let parent = current {
            if let varDecl = parent.as(VariableDeclSyntax.self) {
                if hasViewBuilderAttribute(varDecl.attributes) ||
                    varDecl.bindings.contains(where: { $0.typeAnnotation?.type.trimmedDescription == "some View" }) {
                    return true
                }
            } else if let funcDecl = parent.as(FunctionDeclSyntax.self) {
                if hasViewBuilderAttribute(funcDecl.attributes) ||
                    funcDecl.signature.returnClause?.type.trimmedDescription == "some View" {
                    return true
                }
            }
            current = parent.parent
        }
        return false
    }

    private static func hasViewBuilderAttribute(_ attributes: AttributeListSyntax) -> Bool {
        attributes.contains { element in
            guard let attr = element.as(AttributeSyntax.self) else { return false }
            let name = attr.attributeName.trimmedDescription
            return name == "ViewBuilder" || name.hasSuffix(".ViewBuilder")
        }
    }

    private static func isCurrencyOrGratuityTip(lower: String) -> Bool {
        guard lower.hasPrefix("tip:") else { return false }
        if lower.contains("$") || lower.contains("€") || lower.contains("£")
            || lower.contains("¥") || lower.contains("₹") || lower.contains("%") {
            return true
        }
        let remainder = lower.dropFirst("tip:".count).trimmingCharacters(in: .whitespacesAndNewlines)
        if remainder.isEmpty {
            return true
        }
        if let first = remainder.first, first.isNumber || first == "+" || first == "-" {
            return true
        }
        if gratuityTerms.contains(remainder) {
            return true
        }
        return false
    }

    private static func isInlineTipCopy(
        lower: String,
        hasInterpolation: Bool,
        node: FunctionCallExprSyntax
    ) -> Bool {
        if lower.hasPrefix("pro tip:") || lower.hasPrefix("quick tip:") {
            let prefixLen = lower.hasPrefix("pro tip:") ? "pro tip:".count : "quick tip:".count
            let remainder = String(lower.dropFirst(prefixLen)).trimmingCharacters(in: .whitespacesAndNewlines)
            return !remainder.isEmpty
        }

        if lower.hasPrefix("tip:") {
            let remainder = String(lower.dropFirst("tip:".count)).trimmingCharacters(in: .whitespacesAndNewlines)
            if containsInstructionalCue(in: remainder) {
                return true
            }
            if !hasInterpolation && hasSiblingDismissButton(for: node, allowGenericDismiss: true) {
                return true
            }
            return false
        }

        if SyntaxHelpers.isInsideCall(listLikeContainers, node: node),
           containsGestureCoachingPhrase(in: lower),
           hasSiblingDismissButton(for: node, allowGenericDismiss: false) {
            return true
        }

        return false
    }

    private static func containsInstructionalCue(in lower: String) -> Bool {
        if instructionalPhrases.contains(where: { lower.contains($0) }) {
            return true
        }
        let tokens = lower.components(separatedBy: CharacterSet.alphanumerics.inverted)
        return tokens.contains { instructionalWords.contains($0) }
    }

    private static func containsGestureCoachingPhrase(in lower: String) -> Bool {
        gestureCoachingPhrases.contains { lower.contains($0) }
    }

    private static func hasSiblingDismissButton(
        for node: some SyntaxProtocol,
        allowGenericDismiss: Bool
    ) -> Bool {
        let allowedLabels = allowGenericDismiss ? tipDismissButtonLabels : strictDismissButtonLabels
        var checkedContainers = 0
        var child: Syntax = Syntax(node)

        while let parent = child.parent, checkedContainers < 2 {
            if let closure = parent.as(ClosureExprSyntax.self),
               let owner = enclosingCall(for: closure),
               let name = SyntaxHelpers.calleeName(of: owner) {
                if broadBoundaryContainers.contains(name) {
                    break
                }
                if bannerContainers.contains(name) {
                    if name == "Section" && !isFooterClosure(closure, of: owner) {
                        break
                    }
                    checkedContainers += 1
                    let finder = DismissButtonFinder(allowedLabels: allowedLabels)
                    finder.walk(closure)
                    if finder.found {
                        return true
                    }
                }
            }
            child = parent
        }

        return false
    }

    private static func enclosingCall(for closure: ClosureExprSyntax) -> FunctionCallExprSyntax? {
        guard let parent = closure.parent else { return nil }
        if let call = parent.as(FunctionCallExprSyntax.self) {
            return call
        }
        if let multi = parent.as(MultipleTrailingClosureElementSyntax.self),
           let list = multi.parent?.as(MultipleTrailingClosureElementListSyntax.self),
           let call = list.parent?.as(FunctionCallExprSyntax.self) {
            return call
        }
        if let arg = parent.as(LabeledExprSyntax.self),
           let list = arg.parent?.as(LabeledExprListSyntax.self),
           let call = list.parent?.as(FunctionCallExprSyntax.self) {
            return call
        }
        return nil
    }

    private static func isFooterClosure(
        _ closure: ClosureExprSyntax,
        of call: FunctionCallExprSyntax
    ) -> Bool {
        if let multi = closure.parent?.as(MultipleTrailingClosureElementSyntax.self),
           multi.label.text == "footer" {
            return true
        }
        if let arg = closure.parent?.as(LabeledExprSyntax.self),
           arg.label?.text == "footer" {
            return true
        }
        return false
    }

    private final class DismissButtonFinder: SyntaxVisitor {
        let allowedLabels: Set<String>
        var found = false

        init(allowedLabels: Set<String>) {
            self.allowedLabels = allowedLabels
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            guard let name = SyntaxHelpers.calleeName(of: node) else {
                return .visitChildren
            }
            if InlineTipFooterRule.nonBannerNestedCalls.contains(name) {
                return .skipChildren
            }
            if name == "Button" {
                if buttonMatchesDismissLabel(node) {
                    found = true
                }
                return .skipChildren
            }
            return .visitChildren
        }

        private func buttonMatchesDismissLabel(_ call: FunctionCallExprSyntax) -> Bool {
            if let firstArg = call.arguments.first,
               firstArg.label == nil || firstArg.label?.text == "titleKey",
               let extracted = InlineTipFooterRule.extractStringContent(from: firstArg.expression),
               !extracted.hasInterpolation {
                let normalized = extracted.text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if allowedLabels.contains(normalized) {
                    return true
                }
            }

            if let labelClosure = labelClosure(of: call) {
                let textFinder = ButtonLabelTextFinder(allowedLabels: allowedLabels)
                textFinder.walk(labelClosure)
                if textFinder.found {
                    return true
                }
            }

            return false
        }

        private func labelClosure(of call: FunctionCallExprSyntax) -> ClosureExprSyntax? {
            for extra in call.additionalTrailingClosures where extra.label.text == "label" {
                return extra.closure
            }
            if let labelArg = SyntaxHelpers.argument(labeled: "label", in: call)?.as(ClosureExprSyntax.self) {
                return labelArg
            }
            if SyntaxHelpers.hasArgument(labeled: "action", in: call) {
                return call.trailingClosure
            }
            return nil
        }
    }

    private final class ButtonLabelTextFinder: SyntaxVisitor {
        let allowedLabels: Set<String>
        var found = false

        init(allowedLabels: Set<String>) {
            self.allowedLabels = allowedLabels
            super.init(viewMode: .sourceAccurate)
        }

        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            guard let name = SyntaxHelpers.calleeName(of: node) else {
                return .visitChildren
            }
            if name == "Text" || name == "Label",
               let firstArg = node.arguments.first?.expression,
               let extracted = InlineTipFooterRule.extractStringContent(from: firstArg),
               !extracted.hasInterpolation {
                let normalized = extracted.text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if allowedLabels.contains(normalized) {
                    found = true
                    return .skipChildren
                }
            }
            return .visitChildren
        }
    }
}
