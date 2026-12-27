import Foundation
import LickableCore
import SwiftParser
import SwiftSyntax

public struct ScanOptions: Sendable {
    public var minSeverity: RuleSeverity
    public var includeTests: Bool
    public var includePreviews: Bool
    public var overrideLicks: [String]?
    public var applyIgnores: Bool

    public init(
        minSeverity: RuleSeverity = .info,
        includeTests: Bool = false,
        includePreviews: Bool = false,
        overrideLicks: [String]? = nil,
        applyIgnores: Bool = true
    ) {
        self.minSeverity = minSeverity
        self.includeTests = includeTests
        self.includePreviews = includePreviews
        self.overrideLicks = overrideLicks
        self.applyIgnores = applyIgnores
    }
}

public struct ScanReport: Sendable, Equatable, Codable {
    public let target: String
    public let filesScanned: Int
    public let activeLicks: [String]
    public let minIOSVersion: String
    public let findings: [Finding]
    public let suppressedCount: Int
    public let matchedIgnoreIndices: [Int]

    public var errorCount: Int { findings.filter { $0.severity == .error }.count }
    public var warnCount: Int { findings.filter { $0.severity == .warn }.count }
    public var infoCount: Int { findings.filter { $0.severity == .info }.count }

    public init(
        target: String,
        filesScanned: Int,
        activeLicks: [String],
        minIOSVersion: String,
        findings: [Finding],
        suppressedCount: Int = 0,
        matchedIgnoreIndices: [Int] = []
    ) {
        self.target = target
        self.filesScanned = filesScanned
        self.activeLicks = activeLicks
        self.minIOSVersion = minIOSVersion
        self.findings = findings
        self.suppressedCount = suppressedCount
        self.matchedIgnoreIndices = matchedIgnoreIndices
    }
}

public struct RuleEngine: Sendable {
    public let registry: LickRegistry

    public init(registry: LickRegistry = .default) {
        self.registry = registry
    }

    public func scan(
        targetPath: String,
        project: ProjectContext,
        options: ScanOptions = ScanOptions()
    ) async -> ScanReport {
        let files = discoverSwiftFiles(
            at: targetPath,
            projectRoot: project.rootPath,
            includeTests: options.includeTests,
            excludePaths: project.config.excludePaths
        )

        let activeLicks = registry.activeLicks(for: project, overrideLicks: options.overrideLicks)
        let activeRules = activeLicks
            .flatMap { $0.rules }
            .filter { $0.applicability.isApplicable(to: project) }

        var rawFindings: [Finding] = await withTaskGroup(of: [Finding].self) { group in
            for file in files {
                group.addTask {
                    self.scanFile(
                        absolutePath: file.absolutePath,
                        relativePath: file.relativePath,
                        rules: activeRules,
                        project: project,
                        includePreviews: options.includePreviews
                    )
                }
            }
            var collected: [Finding] = []
            for await fileFindings in group {
                collected.append(contentsOf: fileFindings)
            }
            return collected
        }

        if activeLicks.contains(where: { $0.id == .assetContrast }) {
            let contrastReport = AssetContrastEngine.audit(targetPath: targetPath)
            rawFindings.append(contentsOf: AssetContrastEngine.toFindings(from: contrastReport))
        }

        return finalizeReport(
            target: targetPath,
            filesScanned: files.count,
            activeLicks: activeLicks.map { $0.id.rawValue },
            rawFindings: rawFindings,
            project: project,
            options: options
        )
    }

    public func scanSource(
        _ source: String,
        fileName: String = "Inline.swift",
        project: ProjectContext,
        options: ScanOptions = ScanOptions()
    ) -> ScanReport {
        let activeLicks = registry.activeLicks(for: project, overrideLicks: options.overrideLicks)
        let activeRules = activeLicks
            .flatMap { $0.rules }
            .filter { $0.applicability.isApplicable(to: project) }

        let tree = Parser.parse(source: source)
        let fileContext = FileContext(
            tree: tree,
            sourceText: source,
            relativePath: fileName,
            project: project,
            includePreviews: options.includePreviews
        )
        let rawFindings = activeRules.flatMap { $0.evaluate(in: fileContext) }

        return finalizeReport(
            target: fileName,
            filesScanned: 1,
            activeLicks: activeLicks.map { $0.id.rawValue },
            rawFindings: rawFindings,
            project: project,
            options: options
        )
    }

    private func scanFile(
        absolutePath: String,
        relativePath: String,
        rules: [any LickableRule],
        project: ProjectContext,
        includePreviews: Bool
    ) -> [Finding] {
        guard let source = try? String(contentsOfFile: absolutePath, encoding: .utf8) else {
            return []
        }
        let tree = Parser.parse(source: source)
        let context = FileContext(
            tree: tree,
            sourceText: source,
            relativePath: relativePath,
            project: project,
            includePreviews: includePreviews
        )
        return rules.flatMap { $0.evaluate(in: context) }
    }

    private func finalizeReport(
        target: String,
        filesScanned: Int,
        activeLicks: [String],
        rawFindings: [Finding],
        project: ProjectContext,
        options: ScanOptions
    ) -> ScanReport {
        var finalFindings: [Finding] = []
        var suppressedCount = 0
        var matchedIgnoreIndices: Set<Int> = []

        for var finding in rawFindings {
            if let overrideRaw = project.config.severityOverrides[finding.ruleID]?.lowercased() {
                if overrideRaw == "off" || overrideRaw == "none" {
                    continue
                }
                if let overrideSeverity = RuleSeverity(rawValue: overrideRaw) {
                    finding.severity = overrideSeverity
                }
            }

            if options.applyIgnores {
                var matched = false
                for (idx, entry) in project.ignores.ignores.enumerated() {
                    if entry.matches(ruleID: finding.ruleID, relativeFile: finding.file, line: finding.line) {
                        matchedIgnoreIndices.insert(idx)
                        matched = true
                    }
                }
                if matched {
                    suppressedCount += 1
                    continue
                }
            }

            if finding.severity >= options.minSeverity {
                finalFindings.append(finding)
            }
        }

        finalFindings.sort { lhs, rhs in
            if lhs.file != rhs.file { return lhs.file < rhs.file }
            if lhs.line != rhs.line { return lhs.line < rhs.line }
            if lhs.column != rhs.column { return lhs.column < rhs.column }
            return lhs.ruleID < rhs.ruleID
        }

        return ScanReport(
            target: target,
            filesScanned: filesScanned,
            activeLicks: activeLicks,
            minIOSVersion: project.minIOSVersion.description,
            findings: finalFindings,
            suppressedCount: suppressedCount,
            matchedIgnoreIndices: matchedIgnoreIndices.sorted()
        )
    }

    private struct DiscoveredFile {
        let absolutePath: String
        let relativePath: String
    }

    private func discoverSwiftFiles(
        at targetPath: String,
        projectRoot: String,
        includeTests: Bool,
        excludePaths: [String]
    ) -> [DiscoveredFile] {
        let fm = FileManager.default
        let standardizedTarget = URL(fileURLWithPath: targetPath).resolvingSymlinksInPath().standardizedFileURL.path
        let standardizedRoot = URL(fileURLWithPath: projectRoot).resolvingSymlinksInPath().standardizedFileURL.path
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: standardizedTarget, isDirectory: &isDir) else {
            return []
        }

        if !isDir.boolValue {
            guard standardizedTarget.hasSuffix(".swift") else { return [] }
            let rel = makeRelative(standardizedTarget, to: standardizedRoot)
            return [DiscoveredFile(absolutePath: standardizedTarget, relativePath: rel)]
        }

        let skippedDirs: Set<String> = [
            ".git", ".build", ".swiftpm", "DerivedData", "Pods", "Carthage", "SourcePackages", "node_modules"
        ]
        var results: [DiscoveredFile] = []

        guard let enumerator = fm.enumerator(
            at: URL(fileURLWithPath: standardizedTarget),
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsPackageDescendants]
        ) else {
            return []
        }

        while let item = enumerator.nextObject() as? URL {
            let name = item.lastPathComponent
            if skippedDirs.contains(name) {
                enumerator.skipDescendants()
                continue
            }
            if !includeTests && (name == "Tests" || name == "UITests" || name == "Preview Content") {
                enumerator.skipDescendants()
                continue
            }
            guard item.pathExtension == "swift" else { continue }
            if !includeTests && (name.hasSuffix("Tests.swift") || name.hasSuffix("UITests.swift")) {
                continue
            }
            let abs = item.resolvingSymlinksInPath().standardizedFileURL.path
            let rel = makeRelative(abs, to: standardizedRoot)
            if excludePaths.contains(where: { rel.hasPrefix($0) || rel.contains("/" + $0) }) {
                continue
            }
            results.append(DiscoveredFile(absolutePath: abs, relativePath: rel))
        }

        return results.sorted { $0.relativePath < $1.relativePath }
    }

    private func makeRelative(_ absolutePath: String, to rootPath: String) -> String {
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        if absolutePath.hasPrefix(prefix) {
            return String(absolutePath.dropFirst(prefix.count))
        }
        return URL(fileURLWithPath: absolutePath).lastPathComponent
    }
}
