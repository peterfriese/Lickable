import LickableCore
import SwiftSyntax

public struct MacOSIOSOnlyModifierRule: LickableRule {
    public let id = "LK-MAC02"
    public let name = "Unguarded iOS-only modifier in macOS-targeted codebase"
    public let lickID: LickID = .macos
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .error
    public let applicability = RuleApplicability(requiredPlatform: .macos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "designing-for-macos")
    public let summary = "Calling `.navigationBarTitleDisplayMode`, `.statusBarHidden`, or `.tabViewStyle(.page)` without `#if os(iOS)` fails or degrades on macOS targets."
    public let fix = "Wrap iOS-only view modifiers in `#if os(iOS)` or adopt cross-platform SwiftUI navigation and toolbar patterns."

    private static let iosOnlyModifiers: Set<String> = [
        "navigationBarTitleDisplayMode",
        "statusBarHidden",
        "navigationBarBackButtonHidden",
    ]

    private static let proxyNamespaces: Set<String> = [
        "platform",
        "platformProxy",
        "compat",
        "compatibility",
    ]

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        if Self.isIOSOnlyShareExtensionPath(context.relativePath) {
            return []
        }

        final class Visitor: SyntaxVisitor {
            let rule: MacOSIOSOnlyModifierRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MacOSIOSOnlyModifierRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard let name = SyntaxHelpers.calleeName(of: node),
                      MacOSIOSOnlyModifierRule.iosOnlyModifiers.contains(name) else {
                    return .visitChildren
                }
                if Self.isProxyWrapperCall(node: node) || Self.isInsideIOSCompilerCondition(node: node) {
                    return .visitChildren
                }
                if let finding = context.makeFinding(rule: rule, node: node) {
                    findings.append(finding)
                }
                return .visitChildren
            }

            private static func isProxyWrapperCall(node: FunctionCallExprSyntax) -> Bool {
                guard let member = node.calledExpression.as(MemberAccessExprSyntax.self),
                      let base = member.base else {
                    return false
                }
                if let baseMember = base.as(MemberAccessExprSyntax.self) {
                    return MacOSIOSOnlyModifierRule.proxyNamespaces.contains(baseMember.declName.baseName.text)
                }
                if let baseDecl = base.as(DeclReferenceExprSyntax.self) {
                    return MacOSIOSOnlyModifierRule.proxyNamespaces.contains(baseDecl.baseName.text)
                }
                return false
            }

            private static func isInsideIOSCompilerCondition(node: some SyntaxProtocol) -> Bool {
                var current: Syntax? = node.parent
                while let parent = current {
                    if let ifConfig = parent.as(IfConfigClauseSyntax.self) {
                        let cond = ifConfig.condition?.trimmedDescription ?? ""
                        if cond.contains("os(iOS)") || cond.contains("!os(macOS)") {
                            return true
                        }
                    }
                    current = parent.parent
                }
                return false
            }
        }

        let visitor = Visitor(rule: self, context: context)
        visitor.walk(context.tree)
        return visitor.findings
    }

    private static func isIOSOnlyShareExtensionPath(_ relativePath: String) -> Bool {
        let dirComponents = relativePath
            .split(separator: "/")
            .dropLast()
            .map(String.init)
        return dirComponents.contains { component in
            let lower = component.lowercased()
            if lower == "shareextension"
                || lower == "shareext"
                || lower.hasSuffix("shareextension")
                || lower.hasSuffix("shareext") {
                return true
            }
            // Host-prefixed Share Extension targets such as `SofiaShare/`.
            // Keep bare `Share/` and `Shared/` out of this heuristic.
            return component.hasSuffix("Share") && component.count > 5
        }
    }
}
