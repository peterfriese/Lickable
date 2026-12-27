import Foundation

public struct LickableConfig: Sendable, Equatable, Codable {
    public var schemaVersion: Int
    public var minIOSVersion: SemanticVersion?
    public var targetsIPad: Bool?
    public var targetsIPhoneDuo: Bool?
    public var offlinePosture: OfflinePosture?
    public var enabledLicks: [String]?
    public var disabledLicks: [String]
    public var severityOverrides: [String: String]
    public var excludePaths: [String]

    public static let `default` = LickableConfig(
        schemaVersion: 1,
        minIOSVersion: nil,
        targetsIPad: nil,
        targetsIPhoneDuo: nil,
        offlinePosture: nil,
        enabledLicks: nil,
        disabledLicks: [],
        severityOverrides: [:],
        excludePaths: []
    )

    public init(
        schemaVersion: Int = 1,
        minIOSVersion: SemanticVersion? = nil,
        targetsIPad: Bool? = nil,
        targetsIPhoneDuo: Bool? = nil,
        offlinePosture: OfflinePosture? = nil,
        enabledLicks: [String]? = nil,
        disabledLicks: [String] = [],
        severityOverrides: [String: String] = [:],
        excludePaths: [String] = []
    ) {
        self.schemaVersion = schemaVersion
        self.minIOSVersion = minIOSVersion
        self.targetsIPad = targetsIPad
        self.targetsIPhoneDuo = targetsIPhoneDuo
        self.offlinePosture = offlinePosture
        self.enabledLicks = enabledLicks
        self.disabledLicks = disabledLicks
        self.severityOverrides = severityOverrides
        self.excludePaths = excludePaths
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        self.minIOSVersion = try container.decodeIfPresent(SemanticVersion.self, forKey: .minIOSVersion)
        self.targetsIPad = try container.decodeIfPresent(Bool.self, forKey: .targetsIPad)
        self.targetsIPhoneDuo = try container.decodeIfPresent(Bool.self, forKey: .targetsIPhoneDuo)
        self.offlinePosture = try container.decodeIfPresent(OfflinePosture.self, forKey: .offlinePosture)
        self.enabledLicks = try container.decodeIfPresent([String].self, forKey: .enabledLicks)
        self.disabledLicks = try container.decodeIfPresent([String].self, forKey: .disabledLicks) ?? []
        self.severityOverrides = try container.decodeIfPresent([String: String].self, forKey: .severityOverrides) ?? [:]
        self.excludePaths = try container.decodeIfPresent([String].self, forKey: .excludePaths) ?? []
    }

    public static func load(from projectRoot: String) -> LickableConfig {
        let url = URL(fileURLWithPath: projectRoot)
            .appendingPathComponent(".lickable/config.json")
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(LickableConfig.self, from: data) else {
            return .default
        }
        return decoded
    }
}
