import LickableCore
import SwiftSyntax

public struct OverTintedGlassRule: LickableRule {
    public let id = "LK-G04"
    public let name = "Over-tinted Liquid Glass controls in same view"
    public let lickID: LickID = .liquidGlass
    public let category: RuleCategory = .liquidGlass
    public let defaultSeverity: RuleSeverity = .warn
    public let applicability = RuleApplicability(minIOSVersion: SemanticVersion(major: 26, minor: 0))
    public let appleDocRef: AppleDocRef? = AppleDocRef(
        higTopic: "materials",
        xcodeDoc: "SwiftUI-Implementing-Liquid-Glass-Design.md",
        skill: "swiftui-liquid-glass"
    )
    public let summary = "Tinting multiple floating glass buttons with `.glassProminent` or `.tint(...)` dilutes visual hierarchy and makes glass chrome look heavy."
    public let fix = "Keep secondary glass controls neutral/clear and reserve tinted or `.glassProminent` styling for at most one primary call-to-action per viewport."

    public init() {}

    public func evaluate(in context: FileContext) -> [Finding] {
        final class Visitor: SyntaxVisitor {
            let rule: OverTintedGlassRule
            let context: FileContext
            var findings: [Finding] = []

            init(rule: OverTintedGlassRule, context: FileContext) {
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

                final class TintedGlassCounter: SyntaxVisitor {
                    var prominentNodes: [FunctionCallExprSyntax] = []

                    override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                        let name = SyntaxHelpers.calleeName(of: node)
                        if name == "buttonStyle",
                           let arg = node.arguments.first?.expression,
                           SyntaxHelpers.containsMemberIdentifier(named: "glassProminent", in: arg) {
                            prominentNodes.append(node)
                        } else if name == "glassEffect",
                                  let arg = node.arguments.first?.expression,
                                  arg.trimmedDescription.contains(".tint(") {
                            prominentNodes.append(node)
                        }
                        return .visitChildren
                    }
                }

                let counter = TintedGlassCounter(viewMode: .sourceAccurate)
                counter.walk(node)
                if counter.prominentNodes.count >= 2,
                   let second = counter.prominentNodes.dropFirst().first,
                   let finding = context.makeFinding(
                       rule: rule,
                       node: second,
                       messageOverride: "View applies tinted/prominent Liquid Glass to \(counter.prominentNodes.count) controls; limit prominent tinting to a single primary CTA."
                   ) {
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
