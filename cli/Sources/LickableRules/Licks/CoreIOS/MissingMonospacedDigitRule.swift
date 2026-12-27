import Foundation
import SwiftSyntax

public struct MissingMonospacedDigitRule: LickableRule {
    public let id = "LK-T02"
    public let name = "Live timer Text missing .monospacedDigit()"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .typography
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "typography")
    public let summary = "Live countdown/timer `Text` (e.g., `Text(timerInterval:)`, `Text(..., style: .timer)`, formatted clock/countdown text, or `.contentTransition(.numericText())`) without `.monospacedDigit()` causes horizontal jitter on every tick."
    public let fix = "Attach `.monospacedDigit()` (and `.contentTransition(.numericText())` where animated) so digits align cleanly without shifting neighbors."

    private static let timerDateStyles: Set<String> = [
        "timer", "relative", "offset",
    ]

    private static let timerFormatStyles: Set<String> = [
        "timer", "stopwatch", "timeDuration",
    ]

    private static let nonNumericMemberNames: Set<String> = [
        "name", "title", "label", "description", "status", "state", "message", "subtitle",
    ]

    private static let nonClockInterpolationHints: Set<String> = [
        "host", "port", "url", "scheme", "domain", "key", "name", "title",
        "id", "user", "label", "path", "prefix", "suffix", "category", "namespace",
    ]

    private static let clockInterpolationHints: Set<String> = [
        "hour", "hours", "hr", "hrs", "h",
        "minute", "minutes", "min", "mins", "m",
        "second", "seconds", "sec", "secs", "s",
        "milli", "millis", "ms", "centi", "cs", "tenth", "tenths",
        "elapsed", "remain", "remaining", "left", "timer", "countdown",
        "stopwatch", "duration", "time", "tick", "ticks", "pad", "format",
    ]

    private static let timerContextIdentifiers: [String] = [
        "timer", "countdown", "stopwatch", "elapsed",
        "remainingseconds", "remainingtime", "timeremaining",
        "secondsremaining", "secondsleft", "timeleft",
    ]

    private static let clockRegex = try! NSRegularExpression(
        pattern: #"(?<!\d)\d{1,2}:\d{2}(?::\d{2})?(?:\.\d{1,3})?(?!\d)"#
    )

    private static let amPmSuffixRegex = try! NSRegularExpression(
        pattern: #"^\s*(?:am|pm)\b"#,
        options: [.caseInsensitive]
    )

    private static let strongTimerCueRegex = try! NSRegularExpression(
        pattern: #"\b(?:timer|countdown|stopwatch|elapsed|time\s+left|time\s+remaining)\b"#,
        options: [.caseInsensitive]
    )

    private static let moderateCountdownCueRegex = try! NSRegularExpression(
        pattern: #"\b(?:remaining|left)\b"#,
        options: [.caseInsensitive]
    )

    private static let timeUnitNumberRegex = try! NSRegularExpression(
        pattern: #"\b\d+(?:\.\d+)?(?:\s*(?:ms|sec|secs|second|seconds|min|mins|minute|minutes)|s)\b"#,
        options: [.caseInsensitive]
    )

    private static let secondsUnitNumberRegex = try! NSRegularExpression(
        pattern: #"\b\d+(?:\.\d+)?(?:\s*(?:ms|sec|secs|second|seconds)|s)\b"#,
        options: [.caseInsensitive]
    )

    private static let postInterpolationSecondsUnitRegex = try! NSRegularExpression(
        pattern: #"^(?:s\b|\s*(?:ms|sec|secs|second|seconds)\b)"#,
        options: [.caseInsensitive]
    )

    private static let standaloneClockUnambiguousRegex = try! NSRegularExpression(
        pattern: #"^(?:[+-]?\d{1,2}:\d{2}:\d{2}(?:\.\d{1,3})?|[+-]?\d{1,2}:\d{2}\.\d{1,3}|[+-]\d{1,2}:\d{2}|00:\d{2})$"#
    )

    private static let standaloneTwoDigitClockRegex = try! NSRegularExpression(
        pattern: #"^\d{2}:\d{2}$"#
    )

    private static let formatClockSpecifierRegex = try! NSRegularExpression(
        pattern: #"%(?:\d+\$)?[#0\- +']*\d*(?:\.\d+)?[hlqjz]*[diuoxXfFeEgGaA]:%(?:\d+\$)?[#0\- +']*\d*(?:\.\d+)?[hlqjz]*[diuoxXfFeEgGaA]"#
    )

    private static let formatNumericSpecifierRegex = try! NSRegularExpression(
        pattern: #"%(?:\d+\$)?[#0\- +']*\d*(?:\.\d+)?[hlqjz]*[diuoxXfFeEgGaA]"#
    )

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: MissingMonospacedDigitRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MissingMonospacedDigitRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Text" else {
                    return .visitChildren
                }

                guard MissingMonospacedDigitRule.isLiveTimerOrNumericText(node) else {
                    return .visitChildren
                }

                if !MissingMonospacedDigitRule.hasMonospacedDigitSupport(for: node),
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

    // MARK: - Live Timer & Numeric Detection

    private static func isLiveTimerOrNumericText(_ node: FunctionCallExprSyntax) -> Bool {
        if SyntaxHelpers.hasArgument(labeled: "timerInterval", in: node) {
            return true
        }

        if let styleExpr = SyntaxHelpers.argument(labeled: "style", in: node),
           referencesAnyMember(timerDateStyles, in: styleExpr) {
            return true
        }

        if let formatExpr = SyntaxHelpers.argument(labeled: "format", in: node),
           isTimerOrDurationFormatStyle(formatExpr) {
            return true
        }

        if hasNumericTextContentTransition(on: node) {
            return true
        }

        if isTickingTimelineContextText(node) {
            return true
        }

        let primaryExpr = SyntaxHelpers.argument(labeled: nil, in: node)
            ?? SyntaxHelpers.argument(labeled: "verbatim", in: node)

        if let expr = primaryExpr,
           isTimerOrClockExpression(expr, at: node, allowBindingLookup: true) {
            return true
        }

        return false
    }

    private static func isTimerOrClockExpression(
        _ expr: ExprSyntax,
        at textCall: FunctionCallExprSyntax,
        allowBindingLookup: Bool
    ) -> Bool {
        let unwrapped = unwrapParens(expr)

        if let call = unwrapped.as(FunctionCallExprSyntax.self) {
            if isTimerStringFormatCall(call) {
                return true
            }
            if isTimerFormattedCall(call) {
                return true
            }
        }

        if let literal = unwrapped.as(StringLiteralExprSyntax.self) {
            return isTimerOrClockStringLiteral(literal, at: textCall)
        }

        if allowBindingLookup,
           let declRef = unwrapped.as(DeclReferenceExprSyntax.self),
           let backingExpr = resolveSimpleBindingExpression(named: declRef.baseName.text, near: textCall) {
            return isTimerOrClockExpression(backingExpr, at: textCall, allowBindingLookup: false)
        }

        return false
    }

    private static func isTimerOrDurationFormatStyle(_ expr: ExprSyntax) -> Bool {
        let unwrapped = unwrapParens(expr)
        if referencesAnyMember(timerFormatStyles, in: unwrapped) {
            return true
        }
        if containsTimeWithPatternCall(in: unwrapped) {
            return true
        }
        return false
    }

    private static func isTimerFormattedCall(_ call: FunctionCallExprSyntax) -> Bool {
        guard SyntaxHelpers.calleeName(of: call) == "formatted" else {
            return false
        }
        for arg in call.arguments {
            if isTimerOrDurationFormatStyle(arg.expression) {
                return true
            }
        }
        return false
    }

    private static func isTimerStringFormatCall(_ call: FunctionCallExprSyntax) -> Bool {
        guard let callee = SyntaxHelpers.calleeName(of: call),
              callee == "String" || callee == "NSString",
              let formatArg = SyntaxHelpers.argument(labeled: "format", in: call),
              let formatString = SyntaxHelpers.stringLiteralValue(of: unwrapParens(formatArg)) else {
            return false
        }

        if matches(formatClockSpecifierRegex, in: formatString) {
            return true
        }

        if matches(strongTimerCueRegex, in: formatString),
           matches(formatNumericSpecifierRegex, in: formatString) {
            return true
        }

        return false
    }

    private static func isTimerOrClockStringLiteral(
        _ literal: StringLiteralExprSyntax,
        at textCall: FunctionCallExprSyntax
    ) -> Bool {
        let segments = Array(literal.segments)
        let hasInterpolation = segments.contains { $0.is(ExpressionSegmentSyntax.self) }

        if hasInterpolation && hasColonJoinedClockInterpolation(segments) {
            return true
        }

        let staticText = segments.compactMap { segment -> String? in
            if let textSeg = segment.as(StringSegmentSyntax.self) {
                return textSeg.content.text
            }
            return " "
        }.joined()

        let hasClock = hasNonWallClockMatch(in: staticText)
        let hasStrongCue = matches(strongTimerCueRegex, in: staticText)
        let hasModerateCue = matches(moderateCountdownCueRegex, in: staticText)

        if hasStrongCue {
            if hasClock || matches(timeUnitNumberRegex, in: staticText) {
                return true
            }
            if hasInterpolation && hasPlausiblyNumericInterpolation(segments) {
                return true
            }
        }

        if hasModerateCue {
            if hasClock || matches(secondsUnitNumberRegex, in: staticText) {
                return true
            }
            if hasInterpolation && hasSecondsUnitAfterInterpolation(segments) {
                return true
            }
        }

        if !hasInterpolation {
            let trimmed = staticText.trimmingCharacters(in: .whitespacesAndNewlines)
            if matches(standaloneClockUnambiguousRegex, in: trimmed) {
                return true
            }
            if matches(standaloneTwoDigitClockRegex, in: trimmed),
               hasEnclosingTimerContext(for: textCall) {
                return true
            }
        }

        return false
    }

    private static func hasColonJoinedClockInterpolation(
        _ segments: [StringLiteralSegmentListSyntax.Element]
    ) -> Bool {
        var colonPairs: [(ExprSyntax, ExprSyntax)] = []
        guard segments.count >= 3 else { return false }

        for i in 1..<(segments.count - 1) {
            guard let textSeg = segments[i].as(StringSegmentSyntax.self),
                  textSeg.content.text == ":",
                  let prevExpr = segments[i - 1].as(ExpressionSegmentSyntax.self)?.expressions.first?.expression,
                  let nextExpr = segments[i + 1].as(ExpressionSegmentSyntax.self)?.expressions.first?.expression else {
                continue
            }
            colonPairs.append((prevExpr, nextExpr))
        }

        guard !colonPairs.isEmpty else { return false }

        for (lhs, rhs) in colonPairs {
            if isLikelyNonClockInterpolationExpr(lhs) || isLikelyNonClockInterpolationExpr(rhs) {
                return false
            }
        }

        // Two or more colon-joined interpolations (e.g. \(h):\(m):\(s)) are unambiguously a clock.
        if colonPairs.count >= 2 {
            return true
        }

        let (lhs, rhs) = colonPairs[0]
        return isLikelyClockInterpolationExpr(lhs) || isLikelyClockInterpolationExpr(rhs)
    }

    private static func isLikelyNonClockInterpolationExpr(_ expr: ExprSyntax) -> Bool {
        let tokens = identifierTokens(in: expr)
        return !tokens.isEmpty && tokens.allSatisfy { nonClockInterpolationHints.contains($0) }
    }

    private static func isLikelyClockInterpolationExpr(_ expr: ExprSyntax) -> Bool {
        let text = expr.trimmedDescription
        if text.contains("%") || text.contains("/") || text.contains("60") || text.contains("%02d") {
            return true
        }
        let tokens = identifierTokens(in: expr)
        return tokens.contains { token in
            clockInterpolationHints.contains(token)
        }
    }

    private static func hasPlausiblyNumericInterpolation(
        _ segments: [StringLiteralSegmentListSyntax.Element]
    ) -> Bool {
        for segment in segments {
            guard let exprSeg = segment.as(ExpressionSegmentSyntax.self),
                  let expr = exprSeg.expressions.first?.expression else {
                continue
            }
            let unwrapped = unwrapParens(expr)
            if let member = unwrapped.as(MemberAccessExprSyntax.self),
               nonNumericMemberNames.contains(member.declName.baseName.text.lowercased()) {
                continue
            }
            return true
        }
        return false
    }

    private static func hasSecondsUnitAfterInterpolation(
        _ segments: [StringLiteralSegmentListSyntax.Element]
    ) -> Bool {
        guard segments.count >= 2 else { return false }
        for i in 0..<(segments.count - 1) {
            if segments[i].is(ExpressionSegmentSyntax.self),
               let nextText = segments[i + 1].as(StringSegmentSyntax.self)?.content.text,
               matches(postInterpolationSecondsUnitRegex, in: nextText) {
                return true
            }
        }
        return false
    }

    private static func hasNonWallClockMatch(in text: String) -> Bool {
        let nsText = text as NSString
        let fullRange = NSRange(location: 0, length: nsText.length)
        let matches = clockRegex.matches(in: text, range: fullRange)
        for match in matches {
            let suffixStart = match.range.location + match.range.length
            let suffixRange = NSRange(location: suffixStart, length: nsText.length - suffixStart)
            let suffix = nsText.substring(with: suffixRange)
            if !self.matches(amPmSuffixRegex, in: suffix) {
                return true
            }
        }
        return false
    }

    private static func hasNumericTextContentTransition(on node: FunctionCallExprSyntax) -> Bool {
        for call in ownModifierChainCalls(for: node) {
            guard SyntaxHelpers.calleeName(of: call) == "contentTransition" else { continue }
            for arg in call.arguments {
                if referencesAnyMember(["numericText"], in: arg.expression) {
                    return true
                }
            }
        }
        return false
    }

    private static func isTickingTimelineContextText(_ node: FunctionCallExprSyntax) -> Bool {
        var child: Syntax = Syntax(node)
        while let parent = child.parent {
            if let closure = parent.as(ClosureExprSyntax.self),
               let call = enclosingCall(for: closure),
               SyntaxHelpers.calleeName(of: call) == "TimelineView",
               isTickingTimelineSchedule(call) {
                let paramNames = timelineContextParameterNames(of: closure)
                return argumentsReferenceAnyIdentifier(paramNames, in: node)
            }
            if parent.is(StructDeclSyntax.self) || parent.is(ClassDeclSyntax.self) {
                break
            }
            child = parent
        }
        return false
    }

    private static func isTickingTimelineSchedule(_ call: FunctionCallExprSyntax) -> Bool {
        guard let scheduleExpr = call.arguments.first?.expression else {
            return false
        }
        return referencesAnyMember(["periodic", "animation"], in: scheduleExpr)
    }

    private static func timelineContextParameterNames(of closure: ClosureExprSyntax) -> Set<String> {
        var names: Set<String> = []
        guard let signature = closure.signature,
              let clause = signature.parameterClause else {
            return ["$0"]
        }
        switch clause {
        case .simpleInput(let params):
            for param in params {
                let name = param.name.text
                if name != "_" {
                    names.insert(name)
                }
            }
        case .parameterClause(let paramClause):
            for param in paramClause.parameters {
                let name = (param.secondName ?? param.firstName).text
                if name != "_" {
                    names.insert(name)
                }
            }
        }
        return names
    }

    private static func hasEnclosingTimerContext(for node: FunctionCallExprSyntax) -> Bool {
        var current: Syntax? = node.parent
        while let parent = current {
            if let call = parent.as(FunctionCallExprSyntax.self),
               SyntaxHelpers.calleeName(of: call) == "TimelineView" {
                return true
            }
            if let structDecl = parent.as(StructDeclSyntax.self) {
                return structHasTimerContext(structDecl)
            }
            current = parent.parent
        }
        return false
    }

    private static func structHasTimerContext(_ structDecl: StructDeclSyntax) -> Bool {
        final class ContextFinder: SyntaxVisitor {
            var found = false
            init() { super.init(viewMode: .sourceAccurate) }

            override func visit(_ node: IdentifierPatternSyntax) -> SyntaxVisitorContinueKind {
                if found { return .skipChildren }
                let lower = node.identifier.text.lowercased()
                if MissingMonospacedDigitRule.timerContextIdentifiers.contains(where: { lower.contains($0) }) {
                    found = true
                    return .skipChildren
                }
                return .visitChildren
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if found { return .skipChildren }
                if let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                   let base = member.base?.trimmedDescription,
                   base == "Timer" || base.hasSuffix(".Timer"),
                   member.declName.baseName.text == "publish" || member.declName.baseName.text == "scheduledTimer" {
                    found = true
                    return .skipChildren
                }
                return .visitChildren
            }
        }

        let finder = ContextFinder()
        finder.walk(structDecl)
        return finder.found
    }

    // MARK: - Monospaced Digit Support Detection

    private static func hasMonospacedDigitSupport(for node: FunctionCallExprSyntax) -> Bool {
        let ownCalls = ownModifierChainCalls(for: node)
        var overridesFontLocally = false

        for call in ownCalls {
            if isDirectMonospacedModifier(call) {
                return true
            }
            if SyntaxHelpers.calleeName(of: call) == "font" {
                overridesFontLocally = true
                if fontCallProvidesMonospacedDigits(call) {
                    return true
                }
            }
        }

        // Check enclosing container modifiers that propagate through SwiftUI's environment.
        var child: Syntax = Syntax(node)
        while let parent = child.parent {
            if parent.is(StructDeclSyntax.self)
                || parent.is(ClassDeclSyntax.self)
                || parent.is(FunctionDeclSyntax.self)
                || parent.is(VariableDeclSyntax.self) {
                break
            }

            if let ancestorCall = parent.as(FunctionCallExprSyntax.self),
               ancestorCall.calledExpression.id != child.id {
                for modifierCall in ownModifierChainCalls(for: ancestorCall) {
                    if isDirectMonospacedModifier(modifierCall) {
                        return true
                    }
                    if !overridesFontLocally,
                       SyntaxHelpers.calleeName(of: modifierCall) == "font",
                       fontCallProvidesMonospacedDigits(modifierCall) {
                        return true
                    }
                }
            }
            child = parent
        }

        return false
    }

    private static func isDirectMonospacedModifier(_ call: FunctionCallExprSyntax) -> Bool {
        guard let name = SyntaxHelpers.calleeName(of: call) else { return false }

        if name == "monospacedDigit" {
            return true
        }

        if name == "monospaced" {
            if let firstArg = call.arguments.first?.expression,
               let boolLit = unwrapParens(firstArg).as(BooleanLiteralExprSyntax.self),
               boolLit.literal.text == "false" {
                return false
            }
            return true
        }

        if name == "fontDesign",
           let designArg = call.arguments.first?.expression,
           referencesAnyMember(["monospaced"], in: designArg) {
            return true
        }

        return false
    }

    private static func fontCallProvidesMonospacedDigits(_ call: FunctionCallExprSyntax) -> Bool {
        guard let fontExpr = call.arguments.first?.expression else {
            return false
        }

        final class FontInspector: SyntaxVisitor {
            var providesMonospaced = false
            init() { super.init(viewMode: .sourceAccurate) }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                if providesMonospaced { return .skipChildren }
                if let name = SyntaxHelpers.calleeName(of: node) {
                    if name == "monospacedDigit" {
                        providesMonospaced = true
                        return .skipChildren
                    }
                    if name == "monospaced" {
                        if let firstArg = node.arguments.first?.expression,
                           let boolLit = MissingMonospacedDigitRule.unwrapParens(firstArg).as(BooleanLiteralExprSyntax.self),
                           boolLit.literal.text == "false" {
                            return .visitChildren
                        }
                        providesMonospaced = true
                        return .skipChildren
                    }
                    if let designArg = SyntaxHelpers.argument(labeled: "design", in: node),
                       MissingMonospacedDigitRule.referencesAnyMember(["monospaced"], in: designArg) {
                        providesMonospaced = true
                        return .skipChildren
                    }
                }
                return .visitChildren
            }
        }

        let inspector = FontInspector()
        inspector.walk(fontExpr)
        return inspector.providesMonospaced
    }

    private static func ownModifierChainCalls(for node: FunctionCallExprSyntax) -> [FunctionCallExprSyntax] {
        var calls: [FunctionCallExprSyntax] = []
        var current: Syntax = Syntax(node)

        while let parent = current.parent {
            if let member = parent.as(MemberAccessExprSyntax.self),
               member.base?.id == current.id,
               let parentCall = member.parent?.as(FunctionCallExprSyntax.self),
               parentCall.calledExpression.id == member.id {
                calls.append(parentCall)
                current = Syntax(parentCall)
                continue
            }

            if let tuple = parent.as(TupleExprSyntax.self),
               tuple.elements.count == 1,
               tuple.elements.first?.label == nil {
                current = Syntax(tuple)
                continue
            }

            if let labeled = parent.as(LabeledExprSyntax.self),
               let tuple = labeled.parent?.parent?.as(TupleExprSyntax.self),
               tuple.elements.count == 1,
               labeled.label == nil {
                current = Syntax(tuple)
                continue
            }

            if let exprList = parent.as(ExprListSyntax.self),
               let sequence = exprList.parent?.as(SequenceExprSyntax.self),
               isTextConcatenationSequence(sequence) {
                current = Syntax(sequence)
                continue
            }

            if let infix = parent.as(InfixOperatorExprSyntax.self),
               let op = infix.operator.as(BinaryOperatorExprSyntax.self),
               op.operator.text == "+" {
                current = Syntax(infix)
                continue
            }

            break
        }

        return calls
    }

    private static func isTextConcatenationSequence(_ sequence: SequenceExprSyntax) -> Bool {
        var sawPlus = false
        for element in sequence.elements {
            if let op = element.as(BinaryOperatorExprSyntax.self) {
                if op.operator.text == "+" {
                    sawPlus = true
                } else {
                    return false
                }
            }
        }
        return sawPlus
    }

    // MARK: - Binding & AST Helpers

    private static func resolveSimpleBindingExpression(
        named name: String,
        near node: FunctionCallExprSyntax
    ) -> ExprSyntax? {
        var current: Syntax? = node.parent
        while let parent = current {
            if let block = parent.as(CodeBlockItemListSyntax.self) {
                for item in block {
                    if item.position >= node.position { break }
                    if let varDecl = item.item.as(VariableDeclSyntax.self),
                       let expr = initializerOrBodyExpression(of: varDecl, named: name) {
                        return expr
                    }
                }
            }
            if let structDecl = parent.as(StructDeclSyntax.self) {
                for member in structDecl.memberBlock.members {
                    if let varDecl = member.decl.as(VariableDeclSyntax.self),
                       let expr = initializerOrBodyExpression(of: varDecl, named: name) {
                        return expr
                    }
                }
                break
            }
            current = parent.parent
        }
        return nil
    }

    private static func initializerOrBodyExpression(
        of varDecl: VariableDeclSyntax,
        named name: String
    ) -> ExprSyntax? {
        for binding in varDecl.bindings {
            guard let ident = binding.pattern.as(IdentifierPatternSyntax.self),
                  ident.identifier.text == name else {
                continue
            }
            if let initExpr = binding.initializer?.value {
                return initExpr
            }
            if let accessorBlock = binding.accessorBlock {
                switch accessorBlock.accessors {
                case .getter(let statements):
                    return singleReturnedExpression(in: statements)
                case .accessors(let list):
                    for accessor in list where accessor.accessorSpecifier.text == "get" {
                        if let body = accessor.body {
                            return singleReturnedExpression(in: body.statements)
                        }
                    }
                }
            }
        }
        return nil
    }

    private static func singleReturnedExpression(in statements: CodeBlockItemListSyntax) -> ExprSyntax? {
        guard statements.count == 1, let first = statements.first else { return nil }
        if let ret = first.item.as(ReturnStmtSyntax.self) {
            return ret.expression
        }
        return first.item.as(ExprSyntax.self)
    }

    private static func enclosingCall(for closure: ClosureExprSyntax) -> FunctionCallExprSyntax? {
        if let parentCall = closure.parent?.as(FunctionCallExprSyntax.self) {
            return parentCall
        }
        if let labeled = closure.parent?.as(LabeledExprSyntax.self),
           let parentCall = labeled.parent?.parent?.as(FunctionCallExprSyntax.self) {
            return parentCall
        }
        if let multi = closure.parent?.as(MultipleTrailingClosureElementSyntax.self),
           let parentCall = multi.parent?.parent?.as(FunctionCallExprSyntax.self) {
            return parentCall
        }
        return nil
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

    private final class MemberReferenceFinder: SyntaxVisitor {
        let names: Set<String>
        var found = false
        init(names: Set<String>) {
            self.names = names
            super.init(viewMode: .sourceAccurate)
        }
        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            if names.contains(node.declName.baseName.text) {
                found = true
                return .skipChildren
            }
            return .visitChildren
        }
    }

    private final class TimePatternCallFinder: SyntaxVisitor {
        var found = false
        init() { super.init(viewMode: .sourceAccurate) }
        override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
            if found { return .skipChildren }
            if SyntaxHelpers.calleeName(of: node) == "time",
               SyntaxHelpers.hasArgument(labeled: "pattern", in: node) {
                found = true
                return .skipChildren
            }
            return .visitChildren
        }
    }

    private final class IdentifierTokenCollector: SyntaxVisitor {
        var tokens: [String] = []
        init() { super.init(viewMode: .sourceAccurate) }
        override func visit(_ node: DeclReferenceExprSyntax) -> SyntaxVisitorContinueKind {
            tokens.append(contentsOf: MissingMonospacedDigitRule.splitIdentifierWords(node.baseName.text))
            return .visitChildren
        }
        override func visit(_ node: MemberAccessExprSyntax) -> SyntaxVisitorContinueKind {
            tokens.append(contentsOf: MissingMonospacedDigitRule.splitIdentifierWords(node.declName.baseName.text))
            return .visitChildren
        }
    }

    private static func referencesAnyMember(_ names: Set<String>, in node: some SyntaxProtocol) -> Bool {
        let finder = MemberReferenceFinder(names: names)
        finder.walk(node)
        return finder.found
    }

    private static func containsTimeWithPatternCall(in node: some SyntaxProtocol) -> Bool {
        let finder = TimePatternCallFinder()
        finder.walk(node)
        return finder.found
    }

    private static func argumentsReferenceAnyIdentifier(
        _ names: Set<String>,
        in call: FunctionCallExprSyntax
    ) -> Bool {
        guard !names.isEmpty else { return false }
        final class Finder: SyntaxVisitor {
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
        }
        let finder = Finder(names: names)
        for arg in call.arguments {
            finder.walk(arg.expression)
            if finder.found { return true }
        }
        return false
    }

    private static func identifierTokens(in node: some SyntaxProtocol) -> [String] {
        let collector = IdentifierTokenCollector()
        collector.walk(node)
        return collector.tokens
    }

    private static func splitIdentifierWords(_ raw: String) -> [String] {
        var words: [String] = []
        var current = ""
        for ch in raw {
            if ch == "_" || !ch.isLetter {
                if !current.isEmpty {
                    words.append(current.lowercased())
                    current = ""
                }
                continue
            }
            if ch.isUppercase && !current.isEmpty {
                words.append(current.lowercased())
                current = String(ch)
            } else {
                current.append(ch)
            }
        }
        if !current.isEmpty {
            words.append(current.lowercased())
        }
        return words
    }

    private static func matches(_ regex: NSRegularExpression, in text: String) -> Bool {
        let range = NSRange(location: 0, length: (text as NSString).length)
        return regex.firstMatch(in: text, range: range) != nil
    }
}
