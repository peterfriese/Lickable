import Foundation

public enum ProjectInspector {
    public static func inspect(path: String) -> ProjectContext {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        let exists = fm.fileExists(atPath: path, isDirectory: &isDir)
        let rootPath: String
        if exists && !isDir.boolValue {
            rootPath = URL(fileURLWithPath: path).deletingLastPathComponent().path
        } else {
            rootPath = URL(fileURLWithPath: path).standardizedFileURL.path
        }

        let product = parseProductContract(in: rootPath)
        let brand = parseBrandContract(in: rootPath)
        let config = LickableConfig.load(from: rootPath)
        let ignores = IgnoreStore.load(from: rootPath)
        let buildInfo = inspectBuildFiles(in: rootPath)

        let hasLegacyDesignMD = fm.fileExists(atPath: URL(fileURLWithPath: rootPath).appendingPathComponent("DESIGN.md").path)

        let minIOS = config.minIOSVersion
            ?? product?.minIOSVersion
            ?? buildInfo.minIOSVersion
            ?? SemanticVersion(major: 18, minor: 0)

        let targetsIPad = config.targetsIPad
            ?? product?.targetsIPad
            ?? buildInfo.targetsIPad
            ?? false

        let targetsIPhoneDuo = config.targetsIPhoneDuo
            ?? product?.targetsIPhoneDuo
            ?? false

        let offlinePosture: OfflinePosture
        if let cfg = config.offlinePosture, cfg != .unknown {
            offlinePosture = cfg
        } else if let prod = product?.offlinePosture, prod != .unknown {
            offlinePosture = prod
        } else {
            offlinePosture = .unknown
        }

        var platforms = product?.platforms ?? []
        if platforms.isEmpty {
            var set = buildInfo.detectedPlatforms
            if set.isEmpty {
                set.insert(.ios)
            }
            if targetsIPad {
                set.insert(.ipados)
            }
            platforms = PlatformTarget.allCases.filter { set.contains($0) }
        }

        let appName = product?.appName
            ?? buildInfo.projectName
            ?? URL(fileURLWithPath: rootPath).lastPathComponent

        return ProjectContext(
            rootPath: rootPath,
            appName: appName,
            minIOSVersion: minIOS,
            detectedFromBuildFiles: buildInfo.minIOSVersion,
            targetsIPad: targetsIPad,
            targetsIPhoneDuo: targetsIPhoneDuo,
            offlinePosture: offlinePosture,
            platforms: platforms,
            productContract: product,
            brandContract: brand,
            hasLegacyDesignMD: hasLegacyDesignMD,
            config: config,
            ignores: ignores
        )
    }

    private struct BuildFileInfo {
        var projectName: String?
        var minIOSVersion: SemanticVersion?
        var targetsIPad: Bool?
        var detectedPlatforms: Set<PlatformTarget> = []
    }

    private static let skippedBuildDiscoveryDirs: Set<String> = [
        ".git", "node_modules", ".build", ".swiftpm", "DerivedData",
        "Pods", "Carthage", "SourcePackages", "showcase",
    ]
    private static let maxBuildDiscoveryDepth = 3

    private static func inspectBuildFiles(in rootPath: String) -> BuildFileInfo {
        let fm = FileManager.default
        let rootURL = URL(fileURLWithPath: rootPath)
        var info = BuildFileInfo()

        // 1. Check .xcodeproj/project.pbxproj up to depth 3 (breadth-first so shallower wins)
        let pbxprojURL = findFirstPbxproj(in: rootURL, maxDepth: maxBuildDiscoveryDepth, fm: fm)
        if let pbxprojURL {
            info.projectName = pbxprojURL
                .deletingLastPathComponent()
                .deletingPathExtension()
                .lastPathComponent
            if let contents = try? String(contentsOf: pbxprojURL, encoding: .utf8) {
                let versions = extractMatches(
                    pattern: #"IPHONEOS_DEPLOYMENT_TARGET\s*=\s*"?([0-9]+(?:\.[0-9]+)?)"?\s*;"#,
                    in: contents
                ).compactMap { SemanticVersion(parsing: $0) }
                if let lowest = versions.min() {
                    info.minIOSVersion = lowest
                    info.detectedPlatforms.insert(.ios)
                }
                if contents.contains("MACOSX_DEPLOYMENT_TARGET") || contents.contains("macosx") {
                    info.detectedPlatforms.insert(.macos)
                }
                if contents.contains("WATCHOS_DEPLOYMENT_TARGET") || contents.contains("watchos") {
                    info.detectedPlatforms.insert(.watchos)
                }
                if contents.contains("XROS_DEPLOYMENT_TARGET") || contents.contains("xros") || contents.contains("visionos") {
                    info.detectedPlatforms.insert(.visionos)
                }
                let families = extractMatches(
                    pattern: #"TARGETED_DEVICE_FAMILY\s*=\s*"?([0-9,\s]+)"?\s*;"#,
                    in: contents
                )
                if !families.isEmpty {
                    let hasIPad = families.contains { fam in
                        fam.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.contains("2")
                    }
                    info.targetsIPad = hasIPad
                }
            }
        }

        // 2. Fallback / supplement from Package.swift (root first; bounded BFS if no .xcodeproj was found)
        let rootPackageSwiftURL = rootURL.appendingPathComponent("Package.swift")
        let packageSwiftURL: URL?
        if fm.fileExists(atPath: rootPackageSwiftURL.path) {
            packageSwiftURL = rootPackageSwiftURL
        } else if pbxprojURL == nil {
            packageSwiftURL = findFirstEntry(
                in: rootURL,
                maxDepth: maxBuildDiscoveryDepth,
                fm: fm,
                matching: { $0.lastPathComponent == "Package.swift" ? $0 : nil }
            )
        } else {
            packageSwiftURL = nil
        }

        if let packageSwiftURL,
           let contents = try? String(contentsOf: packageSwiftURL, encoding: .utf8) {
            if info.minIOSVersion == nil {
                let vMatches = extractMatches(
                    pattern: #"\.iOS\s*\(\s*(?:\.v([0-9]+)|"([0-9]+(?:\.[0-9]+)?)")\s*\)"#,
                    in: contents
                ).compactMap { SemanticVersion(parsing: $0) }
                if let lowest = vMatches.min() {
                    info.minIOSVersion = lowest
                    info.detectedPlatforms.insert(.ios)
                }
            }
            if contents.contains(".macOS(") { info.detectedPlatforms.insert(.macos) }
            if contents.contains(".watchOS(") { info.detectedPlatforms.insert(.watchos) }
            if contents.contains(".visionOS(") { info.detectedPlatforms.insert(.visionos) }
        }

        return info
    }

    private static func findFirstPbxproj(in rootURL: URL, maxDepth: Int, fm: FileManager) -> URL? {
        findFirstEntry(in: rootURL, maxDepth: maxDepth, fm: fm) { entry in
            guard entry.pathExtension == "xcodeproj" else { return nil }
            let pbx = entry.appendingPathComponent("project.pbxproj")
            return fm.fileExists(atPath: pbx.path) ? pbx : nil
        }
    }

    private static func findFirstEntry(
        in rootURL: URL,
        maxDepth: Int,
        fm: FileManager,
        matching: (URL) -> URL?
    ) -> URL? {
        var queue: [(url: URL, depth: Int)] = [(rootURL, 0)]
        var index = 0
        while index < queue.count {
            let (dir, depth) = queue[index]
            index += 1

            guard let entries = try? fm.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else {
                continue
            }

            let sorted = entries.sorted { $0.lastPathComponent < $1.lastPathComponent }
            for entry in sorted {
                if skippedBuildDiscoveryDirs.contains(entry.lastPathComponent) {
                    continue
                }
                if let match = matching(entry) {
                    return match
                }
            }

            guard depth < maxDepth else { continue }
            for entry in sorted {
                let name = entry.lastPathComponent
                guard !skippedBuildDiscoveryDirs.contains(name),
                      entry.pathExtension != "xcodeproj",
                      entry.pathExtension != "xcworkspace",
                      (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true else {
                    continue
                }
                queue.append((entry, depth + 1))
            }
        }
        return nil
    }

    private static func parseProductContract(in rootPath: String) -> ProductContract? {
        let candidates = [
            URL(fileURLWithPath: rootPath).appendingPathComponent("PRODUCT.md"),
            URL(fileURLWithPath: rootPath).appendingPathComponent("docs/PRODUCT.md"),
        ]
        guard let url = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }),
              let markdown = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }

        if let fm = FrontmatterParser.parse(markdown: markdown) {
            let platforms = (fm.lists["platforms"] ?? []).compactMap {
                PlatformTarget(rawValue: $0.lowercased())
            }
            let minIOS = fm.scalars["min_ios_version"].flatMap { SemanticVersion(parsing: $0) }
            let posture = fm.scalars["offline_posture"].map { OfflinePosture(parsing: $0) } ?? .unknown
            return ProductContract(
                filePath: url.path,
                appName: fm.scalars["app_name"],
                minIOSVersion: minIOS,
                platforms: platforms,
                targetsIPad: fm.bool(for: "targets_ipad"),
                targetsIPhoneDuo: fm.bool(for: "targets_iphone_duo"),
                offlinePosture: posture
            )
        }

        // Legacy prose fallback (for v0.1.0 PRODUCT.md without YAML frontmatter)
        let lower = markdown.lowercased()
        let posture: OfflinePosture
        if lower.contains("offline-first") || lower.contains("local-first") {
            posture = .offlineFirst
        } else if lower.contains("online-required") {
            posture = .onlineRequired
        } else if lower.contains("hybrid") {
            posture = .hybrid
        } else {
            posture = .unknown
        }
        return ProductContract(
            filePath: url.path,
            targetsIPhoneDuo: lower.contains("iphone duo") ? true : nil,
            offlinePosture: posture
        )
    }

    private static func parseBrandContract(in rootPath: String) -> BrandContract? {
        let candidates = [
            URL(fileURLWithPath: rootPath).appendingPathComponent("BRAND.md"),
            URL(fileURLWithPath: rootPath).appendingPathComponent("docs/BRAND.md"),
        ]
        guard let url = candidates.first(where: { FileManager.default.fileExists(atPath: $0.path) }),
              let markdown = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }

        if let fm = FrontmatterParser.parse(markdown: markdown) {
            let moments = (fm.objectLists["signature_moments"] ?? []).map { dict in
                SignatureMoment(
                    id: dict["id"] ?? "moment",
                    name: dict["name"] ?? dict["id"] ?? "Signature Moment",
                    owner: dict["owner"] ?? "",
                    rationale: dict["rationale"] ?? ""
                )
            }
            let soulBlend: [SoulBlendEntry] = (fm.objectLists["soul_blend"] ?? []).compactMap { dict in
                guard let id = dict["id"], !id.isEmpty else { return nil }
                let weight = dict["weight"].flatMap(Double.init) ?? 0.25
                let role = dict["role"].flatMap { $0.isEmpty ? nil : $0 }
                return SoulBlendEntry(id: id, weight: weight, role: role)
            }
            let rawSoul = fm.scalars["soul"]?.trimmingCharacters(in: .whitespacesAndNewlines)
            let normalizedSoul = (rawSoul?.isEmpty == false) ? rawSoul : nil
            return BrandContract(
                filePath: url.path,
                cupertinoNeighbors: fm.lists["cupertino_neighbors"] ?? [],
                soul: normalizedSoul,
                soulBlend: soulBlend,
                accentColor: fm.scalars["accent_color"],
                typographyDesign: fm.scalars["typography_design"],
                signatureMoments: moments
            )
        }

        return BrandContract(filePath: url.path)
    }

    private static func extractMatches(pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap { match in
            for groupIdx in 1..<match.numberOfRanges {
                let groupRange = match.range(at: groupIdx)
                if groupRange.location != NSNotFound, let swiftRange = Range(groupRange, in: text) {
                    return String(text[swiftRange])
                }
            }
            return nil
        }
    }
}
