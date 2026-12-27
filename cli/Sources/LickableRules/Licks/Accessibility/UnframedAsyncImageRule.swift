import SwiftSyntax

public struct UnframedAsyncImageRule: LickableRule {
    public let id = "LK-X04"
    public let name = "AsyncImage without explicit frame or aspect ratio"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .surfaces
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "images")
    public let summary = "`AsyncImage` without an explicit `.frame(...)` or `.aspectRatio(...)` jumps from 0×0 to full image dimensions when loaded, causing layout shifts."
    public let fix = "Give `AsyncImage` (and its placeholder) a stable `.frame(...)` or `.aspectRatio(..., contentMode:)` so row geometry never jumps on image load."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: UnframedAsyncImageRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: UnframedAsyncImageRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "AsyncImage" else {
                    return .visitChildren
                }
                let chained = SyntaxHelpers.chainedModifierNames(around: node)
                let hasFrameOnCall = chained.contains("frame") || chained.contains("aspectRatio") || chained.contains("containerRelativeFrame")
                let hasFrameInside = SyntaxHelpers.containsDescendantCall(
                    named: ["frame", "aspectRatio", "containerRelativeFrame"],
                    in: node
                )
                if !hasFrameOnCall && !hasFrameInside,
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
