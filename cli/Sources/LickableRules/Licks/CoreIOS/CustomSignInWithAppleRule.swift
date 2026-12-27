import SwiftSyntax

public struct CustomSignInWithAppleRule: LickableRule {
    public let id = "LK-S19"
    public let name = "Custom Sign in with Apple button"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .controls
    public let defaultSeverity: RuleSeverity = .error
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "sign-in-with-apple")
    public let summary = "Hand-rolling a custom `Button` for Sign in with Apple violates Apple HIG and risks App Review rejection."
    public let fix = "Use `AuthenticationServices.SignInWithAppleButton` with `.signInWithAppleButtonStyle(.black)` / `.white` / `.whiteOutline`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: CustomSignInWithAppleRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: CustomSignInWithAppleRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "Button" else {
                    return .visitChildren
                }
                let text = node.trimmedDescription.lowercased()
                let hasSignInCopy = text.contains("sign in with apple") || text.contains("continue with apple")
                let hasAppleLogo = text.contains("apple.logo") || text.contains("applelogo")
                if hasSignInCopy || hasAppleLogo,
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
}
