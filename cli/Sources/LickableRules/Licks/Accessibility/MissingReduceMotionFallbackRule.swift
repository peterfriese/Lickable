import SwiftSyntax

public struct MissingReduceMotionFallbackRule: LickableRule {
    public let id = "LK-X03"
    public let name = "Spatial transition without Reduce Motion parity"
    public let lickID: LickID = .accessibility
    public let category: RuleCategory = .accessibility
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability: RuleApplicability = .always
    public let appleDocRef: AppleDocRef? = AppleDocRef(higTopic: "motion")
    public let summary = "Views using spatial transitions (`.move`, `.slide`, `.scale`) should read `@Environment(\\.accessibilityReduceMotion)` and provide a cross-dissolve/instant fallback."
    public let fix = "Read `@Environment(\\.accessibilityReduceMotion) private var reduceMotion` and fall back to `.opacity` or instant transitions when enabled."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: MissingReduceMotionFallbackRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: MissingReduceMotionFallbackRule, context: FileContext) {
                self.rule = rule
                self.context = context
                super.init(viewMode: .sourceAccurate)
            }

            override func visit(_ node: StructDeclSyntax) -> SyntaxVisitorContinueKind {
                let isView = node.inheritanceClause?.inheritedTypes.contains {
                    let t = $0.type.trimmedDescription
                    return t == "View" || t.hasSuffix(".View")
                } ?? false
                guard isView else { return .visitChildren }

                let structText = node.trimmedDescription
                if structText.contains("accessibilityReduceMotion") {
                    return .visitChildren
                }

                final class TransitionFinder: SyntaxVisitor {
                    var spatialTransition: FunctionCallExprSyntax?

                    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                        if spatialTransition != nil { return .skipChildren }
                        guard SyntaxHelpers.calleeName(of: node) == "transition",
                              let arg = node.arguments.first?.expression else {
                            return .visitChildren
                        }
                        let text = arg.trimmedDescription
                        if text.contains(".move(") || text.contains(".slide") || text.contains(".scale") {
                            spatialTransition = node
                            return .skipChildren
                        }
                        return .visitChildren
                    }
                }

                let finder = TransitionFinder(viewMode: .sourceAccurate)
                finder.walk(node)
                if let match = finder.spatialTransition,
                   let finding = context.makeFinding(rule: rule, node: match) {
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
