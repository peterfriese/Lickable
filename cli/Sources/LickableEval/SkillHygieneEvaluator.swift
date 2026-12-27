import Foundation

public struct SkillHygieneBudgets: Sendable, Equatable {
    public let maxSkillLines: Int
    public let maxAgentsLines: Int

    public static let `default` = SkillHygieneBudgets(maxSkillLines: 150, maxAgentsLines: 60)

    public init(maxSkillLines: Int = 150, maxAgentsLines: Int = 60) {
        self.maxSkillLines = maxSkillLines
        self.maxAgentsLines = maxAgentsLines
    }
}

public enum SkillHygieneEvaluator {
    public static func evaluate(
        repoRoot: String,
        budgets: SkillHygieneBudgets = .default
    ) -> SkillHygieneReport {
        let fm = FileManager.default
        let rootURL = URL(fileURLWithPath: repoRoot).resolvingSymlinksInPath().standardizedFileURL
        let skillDirURL = rootURL.appendingPathComponent("skills/lickable")
        let skillMDURL = skillDirURL.appendingPathComponent("SKILL.md")
        let referencesDirURL = skillDirURL.appendingPathComponent("references")
        let agentsMDURL = rootURL.appendingPathComponent("rules/AGENTS.md")

        var issues: [SkillHygieneIssue] = []
        var brokenLinks: [String] = []
        var unroutedPlaybooks: [String] = []

        let skillText = (try? String(contentsOf: skillMDURL, encoding: .utf8)) ?? ""
        let agentsText = (try? String(contentsOf: agentsMDURL, encoding: .utf8)) ?? ""

        let skillLines = skillText.isEmpty ? 0 : skillText.components(separatedBy: "\n").count
        let agentsLines = agentsText.isEmpty ? 0 : agentsText.components(separatedBy: "\n").count

        if skillText.isEmpty {
            issues.append(SkillHygieneIssue(
                severity: "error",
                file: "skills/lickable/SKILL.md",
                code: "HYG-001",
                message: "SKILL.md is missing or empty."
            ))
        } else {
            if !skillText.hasPrefix("---") {
                issues.append(SkillHygieneIssue(
                    severity: "error",
                    file: "skills/lickable/SKILL.md",
                    code: "HYG-002",
                    message: "SKILL.md is missing required YAML frontmatter."
                ))
            }
            if skillLines > budgets.maxSkillLines {
                issues.append(SkillHygieneIssue(
                    severity: "error",
                    file: "skills/lickable/SKILL.md",
                    code: "HYG-003",
                    message: "SKILL.md has \(skillLines) lines, exceeding progressive-disclosure budget of \(budgets.maxSkillLines) lines."
                ))
            }
        }

        if agentsText.isEmpty {
            issues.append(SkillHygieneIssue(
                severity: "error",
                file: "rules/AGENTS.md",
                code: "HYG-004",
                message: "rules/AGENTS.md is missing or empty."
            ))
        } else if agentsLines > budgets.maxAgentsLines {
            issues.append(SkillHygieneIssue(
                severity: "error",
                file: "rules/AGENTS.md",
                code: "HYG-005",
                message: "rules/AGENTS.md has \(agentsLines) lines, exceeding always-on budget of \(budgets.maxAgentsLines) lines."
            ))
        }

        // Discover all reference playbooks on disk
        let resolvedSkillDirPath = skillDirURL.resolvingSymlinksInPath().standardizedFileURL.path
        var diskPlaybooks: Set<String> = []
        if let enumerator = fm.enumerator(
            at: referencesDirURL.resolvingSymlinksInPath().standardizedFileURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) {
            while let item = enumerator.nextObject() as? URL {
                guard item.pathExtension == "md" else { continue }
                let resolvedItemPath = item.resolvingSymlinksInPath().standardizedFileURL.path
                let prefix = resolvedSkillDirPath.hasSuffix("/") ? resolvedSkillDirPath : resolvedSkillDirPath + "/"
                let rel = resolvedItemPath.hasPrefix(prefix)
                    ? String(resolvedItemPath.dropFirst(prefix.count))
                    : item.lastPathComponent
                diskPlaybooks.insert(rel)
            }
        }

        // Extract all `references/...md` citations from SKILL.md
        let referencedInSkill = extractReferencePaths(in: skillText)
        for ref in referencedInSkill.sorted() {
            let fullURL = skillDirURL.appendingPathComponent(ref)
            if !fm.fileExists(atPath: fullURL.path) {
                brokenLinks.append("SKILL.md -> \(ref)")
                issues.append(SkillHygieneIssue(
                    severity: "error",
                    file: "skills/lickable/SKILL.md",
                    code: "HYG-006",
                    message: "Broken reference in SKILL.md: `\(ref)` does not exist."
                ))
            }
        }

        let routedSet = diskPlaybooks.intersection(referencedInSkill)
        let unrouted = diskPlaybooks.subtracting(referencedInSkill).sorted()
        unroutedPlaybooks = unrouted
        for missing in unrouted {
            issues.append(SkillHygieneIssue(
                severity: "warn",
                file: "skills/lickable/\(missing)",
                code: "HYG-007",
                message: "Playbook `\(missing)` exists on disk but is not routed from SKILL.md."
            ))
        }

        // Check cross-links inside every playbook & web-bias leakage in SKILL.md / AGENTS.md
        for playbook in diskPlaybooks.sorted() {
            let url = skillDirURL.appendingPathComponent(playbook)
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            for ref in extractReferencePaths(in: text) {
                let targetURL = skillDirURL.appendingPathComponent(ref)
                if !fm.fileExists(atPath: targetURL.path) {
                    brokenLinks.append("\(playbook) -> \(ref)")
                    issues.append(SkillHygieneIssue(
                        severity: "error",
                        file: "skills/lickable/\(playbook)",
                        code: "HYG-008",
                        message: "Broken playbook cross-link `\(ref)`."
                    ))
                }
            }
        }

        // Guard against stale web-framework leakage in core prompt surfaces
        let forbiddenWebTokens = ["tailwind", "posttooluse", "css grid", "flexbox", "pageone"]
        for (relFile, content) in [("skills/lickable/SKILL.md", skillText), ("rules/AGENTS.md", agentsText)] {
            let lower = content.lowercased()
            for token in forbiddenWebTokens where lower.contains(token) {
                issues.append(SkillHygieneIssue(
                    severity: "warn",
                    file: relFile,
                    code: "HYG-009",
                    message: "Core Apple prompt surface mentions stale/web-biased term `\(token)`."
                ))
            }
        }

        let errorCount = issues.filter { $0.severity == "error" }.count
        let warnCount = issues.filter { $0.severity == "warn" }.count
        let score = max(0.0, 100.0 - Double(errorCount) * 20.0 - Double(warnCount) * 5.0)
        let passedGuardrails = errorCount == 0

        return SkillHygieneReport(
            repoRoot: rootURL.path,
            score: score,
            skillLineCount: skillLines,
            maxSkillLines: budgets.maxSkillLines,
            agentsLineCount: agentsLines,
            maxAgentsLines: budgets.maxAgentsLines,
            playbooksOnDisk: diskPlaybooks.count,
            playbooksRouted: routedSet.count,
            unroutedPlaybooks: unroutedPlaybooks,
            brokenLinks: brokenLinks.sorted(),
            issues: issues,
            passedGuardrails: passedGuardrails
        )
    }

    private static func extractReferencePaths(in text: String) -> Set<String> {
        guard let regex = try? NSRegularExpression(pattern: #"references/[A-Za-z0-9_\-/]+\.md"#) else {
            return []
        }
        let range = NSRange(text.startIndex..., in: text)
        var results: Set<String> = []
        for match in regex.matches(in: text, range: range) {
            if let r = Range(match.range, in: text) {
                results.insert(String(text[r]))
            }
        }
        return results
    }
}
