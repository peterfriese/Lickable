import Foundation

public struct SemanticVersion: Sendable, Equatable, Hashable, Comparable, Codable, CustomStringConvertible {
    public let major: Int
    public let minor: Int

    public init(major: Int, minor: Int = 0) {
        self.major = major
        self.minor = minor
    }

    public init?(parsing raw: String) {
        let trimmed = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
            .lowercased()
            .replacingOccurrences(of: "ios", with: "")
            .replacingOccurrences(of: "v", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let parts = trimmed.split(separator: ".")
        guard let first = parts.first, let maj = Int(first) else { return nil }
        let minVal: Int
        if parts.count > 1, let parsedMin = Int(parts[1]) {
            minVal = parsedMin
        } else {
            minVal = 0
        }
        self.major = maj
        self.minor = minVal
    }

    public var description: String {
        "\(major).\(minor)"
    }

    public static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        return lhs.minor < rhs.minor
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let parsed = SemanticVersion(parsing: raw) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid version string: \(raw)"
            )
        }
        self = parsed
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }
}

public enum OfflinePosture: String, Sendable, Equatable, Codable, CaseIterable {
    case offlineFirst = "offline-first"
    case hybrid = "hybrid"
    case onlineRequired = "online-required"
    case unknown = "unknown"

    public init(parsing raw: String) {
        let normalized = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch normalized {
        case "offline-first", "offline_first", "offlinefirst", "local-first":
            self = .offlineFirst
        case "hybrid", "sync":
            self = .hybrid
        case "online-required", "online_required", "online-first", "online":
            self = .onlineRequired
        default:
            self = .unknown
        }
    }
}

public enum PlatformTarget: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
    case ios
    case ipados
    case macos
    case watchos
    case visionos
}

public struct SignatureMoment: Sendable, Equatable, Codable {
    public let id: String
    public let name: String
    public let owner: String
    public let rationale: String

    public init(id: String, name: String, owner: String, rationale: String) {
        self.id = id
        self.name = name
        self.owner = owner
        self.rationale = rationale
    }
}

public struct ProductContract: Sendable, Equatable, Codable {
    public let filePath: String
    public let appName: String?
    public let minIOSVersion: SemanticVersion?
    public let platforms: [PlatformTarget]
    public let targetsIPad: Bool?
    public let targetsIPhoneDuo: Bool?
    public let offlinePosture: OfflinePosture

    public init(
        filePath: String,
        appName: String? = nil,
        minIOSVersion: SemanticVersion? = nil,
        platforms: [PlatformTarget] = [],
        targetsIPad: Bool? = nil,
        targetsIPhoneDuo: Bool? = nil,
        offlinePosture: OfflinePosture = .unknown
    ) {
        self.filePath = filePath
        self.appName = appName
        self.minIOSVersion = minIOSVersion
        self.platforms = platforms
        self.targetsIPad = targetsIPad
        self.targetsIPhoneDuo = targetsIPhoneDuo
        self.offlinePosture = offlinePosture
    }
}

public struct SoulBlendEntry: Sendable, Equatable, Codable {
    public let id: String
    public let weight: Double
    public let role: String?

    public init(id: String, weight: Double, role: String? = nil) {
        self.id = id
        self.weight = weight
        self.role = role
    }
}

public struct BrandContract: Sendable, Equatable, Codable {
    public let filePath: String
    public let cupertinoNeighbors: [String]
    public let soul: String?
    public let soulBlend: [SoulBlendEntry]
    public let accentColor: String?
    public let typographyDesign: String?
    public let signatureMoments: [SignatureMoment]

    public init(
        filePath: String,
        cupertinoNeighbors: [String] = [],
        soul: String? = nil,
        soulBlend: [SoulBlendEntry] = [],
        accentColor: String? = nil,
        typographyDesign: String? = nil,
        signatureMoments: [SignatureMoment] = []
    ) {
        self.filePath = filePath
        self.cupertinoNeighbors = cupertinoNeighbors
        self.soul = soul
        self.soulBlend = soulBlend
        self.accentColor = accentColor
        self.typographyDesign = typographyDesign
        self.signatureMoments = signatureMoments
    }
}

public struct ProjectContext: Sendable, Equatable {
    public let rootPath: String
    public let appName: String
    public let minIOSVersion: SemanticVersion
    public let detectedFromBuildFiles: SemanticVersion?
    public let targetsIPad: Bool
    public let targetsIPhoneDuo: Bool
    public let offlinePosture: OfflinePosture
    public let platforms: [PlatformTarget]
    public let productContract: ProductContract?
    public let brandContract: BrandContract?
    public let hasLegacyDesignMD: Bool
    public let config: LickableConfig
    public let ignores: IgnoreFile

    public var liquidGlassEnabled: Bool {
        minIOSVersion >= SemanticVersion(major: 26, minor: 0)
    }

    public init(
        rootPath: String,
        appName: String,
        minIOSVersion: SemanticVersion = SemanticVersion(major: 18, minor: 0),
        detectedFromBuildFiles: SemanticVersion? = nil,
        targetsIPad: Bool = false,
        targetsIPhoneDuo: Bool = false,
        offlinePosture: OfflinePosture = .unknown,
        platforms: [PlatformTarget] = [.ios],
        productContract: ProductContract? = nil,
        brandContract: BrandContract? = nil,
        hasLegacyDesignMD: Bool = false,
        config: LickableConfig = .default,
        ignores: IgnoreFile = .empty
    ) {
        self.rootPath = rootPath
        self.appName = appName
        self.minIOSVersion = minIOSVersion
        self.detectedFromBuildFiles = detectedFromBuildFiles
        self.targetsIPad = targetsIPad
        self.targetsIPhoneDuo = targetsIPhoneDuo
        self.offlinePosture = offlinePosture
        self.platforms = platforms
        self.productContract = productContract
        self.brandContract = brandContract
        self.hasLegacyDesignMD = hasLegacyDesignMD
        self.config = config
        self.ignores = ignores
    }
}
