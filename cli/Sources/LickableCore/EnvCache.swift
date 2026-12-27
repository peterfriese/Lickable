import Foundation

public struct EnvSnapshot: Sendable, Equatable, Codable {
    public var schemaVersion: Int
    public var discoveredAt: String
    public var xcode: XcodeEnvInfo
    public var project: ProjectEnvInfo
    public var adapters: AdapterRouting
    public var tools: [String: ToolEnvStatus]
    public var cooperatingSkills: [String]
    public var simulators: SimulatorsEnvInfo

    public init(
        schemaVersion: Int = 1,
        discoveredAt: String = ISO8601DateFormatter().string(from: Date()),
        xcode: XcodeEnvInfo,
        project: ProjectEnvInfo,
        adapters: AdapterRouting,
        tools: [String: ToolEnvStatus],
        cooperatingSkills: [String],
        simulators: SimulatorsEnvInfo
    ) {
        self.schemaVersion = schemaVersion
        self.discoveredAt = discoveredAt
        self.xcode = xcode
        self.project = project
        self.adapters = adapters
        self.tools = tools
        self.cooperatingSkills = cooperatingSkills
        self.simulators = simulators
    }
}

public struct XcodeEnvInfo: Sendable, Equatable, Codable {
    public var version: String?
    public var build: String?
    public var developerDir: String?
    public var additionalDocsPath: String?
    public var additionalDocsCount: Int

    public init(
        version: String? = nil,
        build: String? = nil,
        developerDir: String? = nil,
        additionalDocsPath: String? = nil,
        additionalDocsCount: Int = 0
    ) {
        self.version = version
        self.build = build
        self.developerDir = developerDir
        self.additionalDocsPath = additionalDocsPath
        self.additionalDocsCount = additionalDocsCount
    }
}

public struct ProjectEnvInfo: Sendable, Equatable, Codable {
    public var appName: String
    public var minIOSVersion: String
    public var liquidGlassEnabled: Bool
    public var targetsIPad: Bool
    public var targetsIPhoneDuo: Bool
    public var platforms: [String]
    public var offlinePosture: String
    public var hasProductContract: Bool
    public var hasBrandContract: Bool
    public var hasLegacyDesignMD: Bool

    public init(from context: ProjectContext) {
        self.appName = context.appName
        self.minIOSVersion = context.minIOSVersion.description
        self.liquidGlassEnabled = context.liquidGlassEnabled
        self.targetsIPad = context.targetsIPad
        self.targetsIPhoneDuo = context.targetsIPhoneDuo
        self.platforms = context.platforms.map { $0.rawValue }
        self.offlinePosture = context.offlinePosture.rawValue
        self.hasProductContract = context.productContract != nil
        self.hasBrandContract = context.brandContract != nil
        self.hasLegacyDesignMD = context.hasLegacyDesignMD
    }
}

public struct AdapterRouting: Sendable, Equatable, Codable {
    public var buildAndRun: [String]
    public var simulatorLifecycle: [String]
    public var accessibilityTree: [String]
    public var screenshots: [String]
    public var uiAutomation: [String]
    public var appleDocs: [String]
    public var linting: [String]

    public init(
        buildAndRun: [String] = [],
        simulatorLifecycle: [String] = [],
        accessibilityTree: [String] = [],
        screenshots: [String] = [],
        uiAutomation: [String] = [],
        appleDocs: [String] = [],
        linting: [String] = []
    ) {
        self.buildAndRun = buildAndRun
        self.simulatorLifecycle = simulatorLifecycle
        self.accessibilityTree = accessibilityTree
        self.screenshots = screenshots
        self.uiAutomation = uiAutomation
        self.appleDocs = appleDocs
        self.linting = linting
    }
}

public struct ToolEnvStatus: Sendable, Equatable, Codable {
    public var available: Bool
    public var via: String?
    public var path: String?
    public var version: String?
    public var details: [String: String]?

    public init(
        available: Bool,
        via: String? = nil,
        path: String? = nil,
        version: String? = nil,
        details: [String: String]? = nil
    ) {
        self.available = available
        self.via = via
        self.path = path
        self.version = version
        self.details = details
    }
}

public struct SimulatorsEnvInfo: Sendable, Equatable, Codable {
    public var compactIPhone: String?
    public var iPad: String?
    public var iPhoneDuo: String?
    public var appleWatch: String?
    public var visionPro: String?
    public var iosRuntimes: [String]
    public var watchOSRuntimes: [String]
    public var visionOSRuntimes: [String]

    public init(
        compactIPhone: String? = nil,
        iPad: String? = nil,
        iPhoneDuo: String? = nil,
        appleWatch: String? = nil,
        visionPro: String? = nil,
        iosRuntimes: [String] = [],
        watchOSRuntimes: [String] = [],
        visionOSRuntimes: [String] = []
    ) {
        self.compactIPhone = compactIPhone
        self.iPad = iPad
        self.iPhoneDuo = iPhoneDuo
        self.appleWatch = appleWatch
        self.visionPro = visionPro
        self.iosRuntimes = iosRuntimes
        self.watchOSRuntimes = watchOSRuntimes
        self.visionOSRuntimes = visionOSRuntimes
    }
}

public enum EnvCache {
    public static func fileURL(in projectRoot: String) -> URL {
        URL(fileURLWithPath: projectRoot).appendingPathComponent(".lickable/env.json")
    }

    public static func save(_ snapshot: EnvSnapshot, to projectRoot: String, ensureGitignore: Bool = true) throws {
        let url = fileURL(in: projectRoot)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)
        try data.write(to: url, options: .atomic)

        if ensureGitignore {
            try ensureEnvIgnored(in: projectRoot)
        }
    }

    public static func ensureEnvIgnored(in projectRoot: String) throws {
        let gitignoreURL = URL(fileURLWithPath: projectRoot).appendingPathComponent(".gitignore")
        let entry = ".lickable/env.json"
        if FileManager.default.fileExists(atPath: gitignoreURL.path),
           let existing = try? String(contentsOf: gitignoreURL, encoding: .utf8) {
            let lines = existing.components(separatedBy: .newlines).map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            if lines.contains(entry) || lines.contains(".lickable/env.json") {
                return
            }
            let prefix = existing.hasSuffix("\n") || existing.isEmpty ? "" : "\n"
            try (existing + prefix + entry + "\n").write(to: gitignoreURL, atomically: true, encoding: .utf8)
        }
    }
}
