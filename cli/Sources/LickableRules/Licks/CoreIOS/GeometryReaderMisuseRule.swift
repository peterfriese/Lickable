import SwiftSyntax

public struct GeometryReaderMisuseRule: LickableRule {
    public let id = "LK-S15"
    public let name = "GeometryReader layout usage"
    public let lickID: LickID = .coreIOS
    public let category: RuleCategory = .controls
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "layout", skill: "app-resizability")
    public let summary = "`GeometryReader` expands greedily and can corrupt intrinsic list row heights or rebuild native `ProgressView(value:)` bars."
    public let fix = "Prefer `ProgressView(value:)`, `Gauge`, `AnyLayout`, `ViewThatFits`, `.containerRelativeFrame(...)`, or `.onGeometryChange(...)`."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: GeometryReaderMisuseRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: GeometryReaderMisuseRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                guard SyntaxHelpers.calleeName(of: node) == "GeometryReader" else {
                    return .visitChildren
                }
                if let finding = context.makeFinding(rule: rule, node: node) {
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
