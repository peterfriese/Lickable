import Foundation

public struct IgnoreEntry: Sendable, Equatable, Codable {
    public var rule: String
    public var file: String
    public var line: Int?
    public var reason: String
    public var signatureMoment: String?
    public var addedAt: String

    public init(
        rule: String,
        file: String,
        line: Int? = nil,
        reason: String,
        signatureMoment: String? = nil,
        addedAt: String = ISO8601DateFormatter().string(from: Date())
    ) {
        self.rule = rule
        self.file = file
        self.line = line
        self.reason = reason
        self.signatureMoment = signatureMoment
        self.addedAt = addedAt
    }

    public func matches(ruleID: String, relativeFile: String, line: Int) -> Bool {
        guard self.rule == "*" || self.rule.caseInsensitiveCompare(ruleID) == .orderedSame else {
            return false
        }
        let normalizedEntry = Self.normalizePath(self.file)
        let normalizedTarget = Self.normalizePath(relativeFile)
        guard normalizedEntry == normalizedTarget || normalizedTarget.hasSuffix("/" + normalizedEntry) else {
            return false
        }
        if let expectedLine = self.line {
            return expectedLine == line
        }
        return true
    }

    private static func normalizePath(_ path: String) -> String {
        var result = path.trimmingCharacters(in: .whitespacesAndNewlines)
        while result.hasPrefix("./") {
            result = String(result.dropFirst(2))
        }
        return result
    }
}

public struct IgnoreFile: Sendable, Equatable, Codable {
    public var schemaVersion: Int
    public var ignores: [IgnoreEntry]

    public static let empty = IgnoreFile(schemaVersion: 1, ignores: [])

    public init(schemaVersion: Int = 1, ignores: [IgnoreEntry] = []) {
        self.schemaVersion = schemaVersion
        self.ignores = ignores
    }

    public func isIgnored(ruleID: String, relativeFile: String, line: Int) -> Bool {
        ignores.contains { $0.matches(ruleID: ruleID, relativeFile: relativeFile, line: line) }
    }
}

public enum IgnoreStore {
    public static func fileURL(in projectRoot: String) -> URL {
        URL(fileURLWithPath: projectRoot).appendingPathComponent(".lickable/ignores.json")
    }

    public static func load(from projectRoot: String) -> IgnoreFile {
        let url = fileURL(in: projectRoot)
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(IgnoreFile.self, from: data) else {
            return .empty
        }
        return decoded
    }

    public static func save(_ ignoreFile: IgnoreFile, to projectRoot: String) throws {
        let url = fileURL(in: projectRoot)
        let dir = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(ignoreFile)
        try data.write(to: url, options: .atomic)
    }
}
