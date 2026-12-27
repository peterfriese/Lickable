import LickableCore
import SwiftSyntax

public struct WatchOSDenseHorizontalStackRule: LickableRule {
    public let id = "LK-WCH02"
    public let name = "Crowded multi-column HStack on narrow watchOS screen"
    public let lickID: LickID = .watchos
    public let category: RuleCategory = .adaptivity
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(requiredPlatform: .watchos)
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "designing-for-watchos")
    public let summary = "Packing 4 or more `Text`/`Button` elements horizontally inside an `HStack` crushes legibility and tap targets on Apple Watch."
    public let fix = "Use single-column vertical `List` / `VStack` stacks or `TabView(.verticalPage)` for glanceable wrist hierarchy."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: WatchOSDenseHorizontalStackRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: WatchOSDenseHorizontalStackRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "HStack",
                      let closure = node.trailingClosure else {
                    return .visitChildren
                }
                let count = SyntaxHelpers.countDescendantCalls(named: "Text", in: closure)
                    + SyntaxHelpers.countDescendantCalls(named: "Button", in: closure)
                if count >= 4, let finding = context.makeFinding(rule: rule, node: node) {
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
