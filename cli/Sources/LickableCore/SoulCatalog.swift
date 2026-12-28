import Foundation

public enum SoulKind: String, Sendable, Equatable, Codable, CaseIterable {
    case standard
    case original
    case blend
}

public enum SoulSourceScope: String, Sendable, Equatable, Codable {
    case project
    case global
    case standard
    case embedded
}

public struct SoulAxes: Sendable, Equatable, Codable {
    public let restraint: Int
    public let density: Int
    public let warmth: Int
    public let playfulness: Int
    public let motionExpressiveness: Int

    public init(
        restraint: Int = 8,
        density: Int = 5,
        warmth: Int = 6,
        playfulness: Int = 4,
        motionExpressiveness: Int = 5
    ) {
        self.restraint = Self.clamp(restraint)
        self.density = Self.clamp(density)
        self.warmth = Self.clamp(warmth)
        self.playfulness = Self.clamp(playfulness)
        self.motionExpressiveness = Self.clamp(motionExpressiveness)
    }

    private static func clamp(_ value: Int) -> Int {
        min(max(value, 1), 10)
    }

    public static func blend(
        _ primary: SoulAxes,
        primaryWeight: Double,
        _ secondary: SoulAxes,
        secondaryWeight: Double
    ) -> SoulAxes {
        let total = max(primaryWeight + secondaryWeight, 0.0001)
        let w1 = primaryWeight / total
        let w2 = secondaryWeight / total
        func mix(_ a: Int, _ b: Int) -> Int {
            Int((Double(a) * w1 + Double(b) * w2).rounded())
        }
        return SoulAxes(
            restraint: mix(primary.restraint, secondary.restraint),
            density: mix(primary.density, secondary.density),
            warmth: mix(primary.warmth, secondary.warmth),
            playfulness: mix(primary.playfulness, secondary.playfulness),
            motionExpressiveness: mix(primary.motionExpressiveness, secondary.motionExpressiveness)
        )
    }
}

public struct SoulSwiftUIDefaults: Sendable, Equatable, Codable {
    public let fontDesign: String
    public let symbolWeight: String
    public let symbolRendering: String
    public let accentStrategy: String
    public let springProfile: String
    public let hapticProfile: String

    public init(
        fontDesign: String = "default",
        symbolWeight: String = "regular",
        symbolRendering: String = "hierarchical",
        accentStrategy: String = "single-cohesive-accent",
        springProfile: String = "fluid",
        hapticProfile: String = "subtle"
    ) {
        self.fontDesign = fontDesign
        self.symbolWeight = symbolWeight
        self.symbolRendering = symbolRendering
        self.accentStrategy = accentStrategy
        self.springProfile = springProfile
        self.hapticProfile = hapticProfile
    }
}

public struct SoulDefinition: Sendable, Equatable, Codable {
    public let id: String
    public let name: String
    public let companies: [String]
    public let knownFor: String
    public let lineage: String
    public let kind: SoulKind
    public let scope: SoulSourceScope
    public let filePath: String?
    public let axes: SoulAxes
    public let swiftuiDefaults: SoulSwiftUIDefaults
    public let markdownBody: String

    public init(
        id: String,
        name: String,
        companies: [String],
        knownFor: String,
        lineage: String,
        kind: SoulKind,
        scope: SoulSourceScope,
        filePath: String? = nil,
        axes: SoulAxes = SoulAxes(),
        swiftuiDefaults: SoulSwiftUIDefaults = SoulSwiftUIDefaults(),
        markdownBody: String = ""
    ) {
        self.id = id
        self.name = name
        self.companies = companies
        self.knownFor = knownFor
        self.lineage = lineage
        self.kind = kind
        self.scope = scope
        self.filePath = filePath
        self.axes = axes
        self.swiftuiDefaults = swiftuiDefaults
        self.markdownBody = markdownBody
    }
}

public struct SoulValidationIssue: Sendable, Equatable, Codable {
    public let severity: String // "error" | "warn"
    public let soulID: String
    public let filePath: String?
    public let message: String

    public init(severity: String, soulID: String, filePath: String? = nil, message: String) {
        self.severity = severity
        self.soulID = soulID
        self.filePath = filePath
        self.message = message
    }
}

public enum SoulCatalogError: Error, LocalizedError {
    case unknownSoul(String)
    case invalidID(String)
    case invalidBlendSpec(String)

    public var errorDescription: String? {
        switch self {
        case .unknownSoul(let id):
            return "Unknown Soul '\(id)'. Run `lickable soul list` to see available Standards and Originals."
        case .invalidID(let raw):
            return "Invalid Soul ID '\(raw)'. Use lowercase letters, digits, and hyphens (e.g., 'nordic-workshop')."
        case .invalidBlendSpec(let spec):
            return "Invalid blend spec '\(spec)'. Expected '<id>' or '<id>:<weight>' (e.g., 'dieter-rams:75')."
        }
    }
}

public enum SoulCatalog {
    public static let canonicalStandardOrder: [String] = [
        "jony-ive",
        "dieter-rams",
        "mies-van-der-rohe",
        "matias-duarte",
        "susan-kare",
        "massimo-vignelli",
        "kenya-hara",
        "jesper-kouthoofd",
        "edward-tufte",
        "bill-atkinson",
        "charles-and-ray-eames",
        "don-norman",
    ]

    public static func sanitizeID(_ raw: String) -> String {
        let lower = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-"))
        var result = ""
        var prevHyphen = false
        for scalar in lower.unicodeScalars {
            if allowed.contains(scalar) {
                let ch = Character(scalar)
                if ch == "-" {
                    if !prevHyphen && !result.isEmpty {
                        result.append("-")
                        prevHyphen = true
                    }
                } else {
                    result.append(ch)
                    prevHyphen = false
                }
            } else if !prevHyphen && !result.isEmpty {
                result.append("-")
                prevHyphen = true
            }
        }
        while result.hasSuffix("-") {
            result.removeLast()
        }
        return result
    }

    public static func projectSoulsDirectory(for projectRoot: String) -> String {
        URL(fileURLWithPath: projectRoot)
            .appendingPathComponent(".lickable/souls")
            .path
    }

    public static func globalSoulsDirectory(
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path
    ) -> String {
        URL(fileURLWithPath: homeDirectory)
            .appendingPathComponent(".config/lickable/souls")
            .path
    }

    public static func resolveStandardSoulsDirectory(
        explicit: String? = nil,
        currentDirectory: String = FileManager.default.currentDirectoryPath,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path
    ) -> String? {
        let fm = FileManager.default
        if let explicit, !explicit.isEmpty {
            let std = URL(fileURLWithPath: explicit).standardizedFileURL.path
            if fm.fileExists(atPath: std) { return std }
        }
        if let envDir = ProcessInfo.processInfo.environment["LICKABLE_SOULS_DIR"],
           !envDir.isEmpty,
           fm.fileExists(atPath: envDir) {
            return URL(fileURLWithPath: envDir).standardizedFileURL.path
        }
        if let sourceRoot = HarnessInstaller.resolveSourceRoot(explicit: nil, currentDirectory: currentDirectory) {
            let candidate = "\(sourceRoot)/skills/lickable/souls"
            if fm.fileExists(atPath: candidate) { return candidate }
        }

        let installedCandidates = [
            "\(homeDirectory)/.gemini/config/plugins/lickable/skills/lickable/souls",
            "\(homeDirectory)/.agents/skills/lickable/souls",
            "\(homeDirectory)/.claude/skills/lickable/souls",
            "\(homeDirectory)/.cursor/skills/lickable/souls",
            "\(homeDirectory)/.config/opencode/skills/lickable/souls",
            "/opt/homebrew/share/lickable/souls",
            "/usr/local/share/lickable/souls",
        ]
        for candidate in installedCandidates where fm.fileExists(atPath: candidate) {
            return candidate
        }
        return nil
    }

    public static func parse(
        markdown: String,
        fallbackID: String,
        scope: SoulSourceScope,
        filePath: String? = nil
    ) -> SoulDefinition? {
        guard let fm = FrontmatterParser.parse(markdown: markdown) else {
            return nil
        }

        let rawID = fm.scalars["id"] ?? fallbackID
        let id = sanitizeID(rawID)
        guard !id.isEmpty else { return nil }

        let name = fm.scalars["name"] ?? id
        let companies = fm.lists["companies"] ?? []
        let knownFor = fm.scalars["known_for"] ?? ""
        let lineage = fm.scalars["lineage"] ?? ""
        let kind = fm.scalars["kind"].flatMap { SoulKind(rawValue: $0.lowercased()) }
            ?? (scope == .standard || scope == .embedded ? .standard : .original)

        let axesMap = fm.maps["axes"] ?? [:]
        let axes = SoulAxes(
            restraint: axesMap["restraint"].flatMap(Int.init) ?? 8,
            density: axesMap["density"].flatMap(Int.init) ?? 5,
            warmth: axesMap["warmth"].flatMap(Int.init) ?? 6,
            playfulness: axesMap["playfulness"].flatMap(Int.init) ?? 4,
            motionExpressiveness: axesMap["motion_expressiveness"].flatMap(Int.init) ?? 5
        )

        let defaultsMap = fm.maps["swiftui_defaults"] ?? [:]
        let defaults = SoulSwiftUIDefaults(
            fontDesign: defaultsMap["font_design"] ?? "default",
            symbolWeight: defaultsMap["symbol_weight"] ?? "regular",
            symbolRendering: defaultsMap["symbol_rendering"] ?? "hierarchical",
            accentStrategy: defaultsMap["accent_strategy"] ?? "single-cohesive-accent",
            springProfile: defaultsMap["spring_profile"] ?? "fluid",
            hapticProfile: defaultsMap["haptic_profile"] ?? "subtle"
        )

        let body = FrontmatterParser.body(markdown: markdown)

        return SoulDefinition(
            id: id,
            name: name,
            companies: companies,
            knownFor: knownFor,
            lineage: lineage,
            kind: kind,
            scope: scope,
            filePath: filePath,
            axes: axes,
            swiftuiDefaults: defaults,
            markdownBody: body
        )
    }

    public static func loadAll(
        projectRoot: String,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path,
        standardSoulsDir: String? = nil
    ) -> [SoulDefinition] {
        var byID: [String: SoulDefinition] = [:]

        // 1. Embedded fallback Standards (ensures standalone CLI binaries always work)
        for fallback in builtInFallbackStandards {
            byID[fallback.id] = fallback
        }

        // 2. On-disk built-in Standards (richer full Markdown profiles)
        if let dir = resolveStandardSoulsDirectory(
            explicit: standardSoulsDir,
            currentDirectory: projectRoot,
            homeDirectory: homeDirectory
        ) {
            for soul in loadDirectory(dir, scope: .standard) {
                byID[soul.id] = soul
            }
        }

        // 3. Global user Originals (~/.config/lickable/souls)
        let globalDir = globalSoulsDirectory(homeDirectory: homeDirectory)
        for soul in loadDirectory(globalDir, scope: .global) {
            byID[soul.id] = soul
        }

        // 4. Project-local Originals (<project>/.lickable/souls) — highest precedence
        let projectDir = projectSoulsDirectory(for: projectRoot)
        for soul in loadDirectory(projectDir, scope: .project) {
            byID[soul.id] = soul
        }

        let orderIndex = Dictionary(uniqueKeysWithValues: canonicalStandardOrder.enumerated().map { ($1, $0) })
        return byID.values.sorted { lhs, rhs in
            let lhsIsStd = lhs.kind == .standard
            let rhsIsStd = rhs.kind == .standard
            if lhsIsStd != rhsIsStd {
                return lhsIsStd
            }
            if lhsIsStd, let lIdx = orderIndex[lhs.id], let rIdx = orderIndex[rhs.id] {
                return lIdx < rIdx
            }
            return lhs.id < rhs.id
        }
    }

    public static func resolve(
        id: String,
        projectRoot: String,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path,
        standardSoulsDir: String? = nil
    ) -> SoulDefinition? {
        let normalized = sanitizeID(id)
        guard !normalized.isEmpty else { return nil }
        return loadAll(
            projectRoot: projectRoot,
            homeDirectory: homeDirectory,
            standardSoulsDir: standardSoulsDir
        ).first(where: { $0.id == normalized })
    }

    public static func loadDirectory(_ directoryPath: String, scope: SoulSourceScope) -> [SoulDefinition] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: directoryPath),
              let entries = try? fm.contentsOfDirectory(
                  at: URL(fileURLWithPath: directoryPath),
                  includingPropertiesForKeys: [.isRegularFileKey],
                  options: [.skipsHiddenFiles]
              ) else {
            return []
        }

        return entries
            .filter { $0.pathExtension.lowercased() == "md" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { url in
                guard let content = try? String(contentsOf: url, encoding: .utf8) else { return nil }
                let fallbackID = url.deletingPathExtension().lastPathComponent
                return parse(markdown: content, fallbackID: fallbackID, scope: scope, filePath: url.path)
            }
    }

    @discardableResult
    public static func applyToBrand(
        primaryID: String,
        blend: [SoulBlendEntry] = [],
        in projectRoot: String
    ) throws -> String {
        let fm = FileManager.default
        let rootURL = URL(fileURLWithPath: projectRoot).standardizedFileURL
        let rootBrand = rootURL.appendingPathComponent("BRAND.md")
        let docsBrand = rootURL.appendingPathComponent("docs/BRAND.md")
        let targetURL = fm.fileExists(atPath: rootBrand.path)
            ? rootBrand
            : (fm.fileExists(atPath: docsBrand.path) ? docsBrand : rootBrand)

        let renderedSoulLines = renderSoulFrontmatterBlock(primaryID: primaryID, blend: blend)

        if fm.fileExists(atPath: targetURL.path),
           let existing = try? String(contentsOf: targetURL, encoding: .utf8) {
            let updated = upsertSoulInMarkdown(existing, soulBlock: renderedSoulLines)
            try updated.write(to: targetURL, atomically: true, encoding: .utf8)
            return targetURL.path
        }

        let appName = rootURL.lastPathComponent
        let fresh = """
        ---
        schema_version: 1
        cupertino_neighbors: ["Notes", "Reminders"]
        \(renderedSoulLines)
        accent_color: "AccentColor"
        typography_design: "default"
        ---

        # \(appName) — Brand & Native Craft Contract

        ## Authored Identity
        - **Design Soul:** `\(primaryID)`\(blend.isEmpty ? "" : " blended with " + blend.map { "`\($0.id)` (\(Int(($0.weight * 100).rounded()))%)" }.joined(separator: ", "))
        - **Native Floor:** Canonical Apple HIG structure (`List(.insetGrouped)`, `Form`, semantic surfaces, Dynamic Type AX, WCAG AA, Restraint) always holds.
        """
        try fresh.write(to: targetURL, atomically: true, encoding: .utf8)
        return targetURL.path
    }

    @discardableResult
    public static func composeOriginal(
        id rawID: String,
        name: String,
        companies: [String] = [],
        knownFor: String = "",
        lineage: String = "Custom Studio Original",
        axes: SoulAxes = SoulAxes(),
        swiftuiDefaults: SoulSwiftUIDefaults = SoulSwiftUIDefaults(),
        ethos: String? = nil,
        in projectRoot: String,
        global: Bool = false,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path
    ) throws -> String {
        let id = sanitizeID(rawID)
        guard !id.isEmpty else {
            throw SoulCatalogError.invalidID(rawID)
        }

        let dirPath = global
            ? globalSoulsDirectory(homeDirectory: homeDirectory)
            : projectSoulsDirectory(for: projectRoot)
        let dirURL = URL(fileURLWithPath: dirPath)
        try FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)

        let fileURL = dirURL.appendingPathComponent("\(id).md")
        let companiesYAML = companies.isEmpty
            ? "[\"Studio Original\"]"
            : "[" + companies.map { "\"\(escapeYAML($0))\"" }.joined(separator: ", ") + "]"
        let knownForText = knownFor.isEmpty ? "Custom house aesthetic defined for this studio" : knownFor
        let ethosText = ethos ?? "Describe in 2–3 sentences the visual, spatial, and tactile philosophy that makes this style unmistakable while honoring the Cupertino Craft Floor."

        let markdown = """
        ---
        schema_version: 1
        id: \(id)
        name: "\(escapeYAML(name))"
        companies: \(companiesYAML)
        known_for: "\(escapeYAML(knownForText))"
        lineage: "\(escapeYAML(lineage))"
        kind: original
        axes:
          restraint: \(axes.restraint)
          density: \(axes.density)
          warmth: \(axes.warmth)
          playfulness: \(axes.playfulness)
          motion_expressiveness: \(axes.motionExpressiveness)
        swiftui_defaults:
          font_design: "\(escapeYAML(swiftuiDefaults.fontDesign))"
          symbol_weight: "\(escapeYAML(swiftuiDefaults.symbolWeight))"
          symbol_rendering: "\(escapeYAML(swiftuiDefaults.symbolRendering))"
          accent_strategy: "\(escapeYAML(swiftuiDefaults.accentStrategy))"
          spring_profile: "\(escapeYAML(swiftuiDefaults.springProfile))"
          haptic_profile: "\(escapeYAML(swiftuiDefaults.hapticProfile))"
        ---

        # \(name) — \(lineage)

        > **Inspiration & Lineage:** \(companies.isEmpty ? "Studio Original" : companies.joined(separator: ", "))
        > **Known For:** \(knownForText)

        ## Core Ethos
        \(ethosText)

        ## Pass-Specific Guidance
        - **`shape`:** Keep navigation and modality canonical while matching your preferred density (`\(axes.density)/10`) and spatial rhythm.
        - **`palette`:** Use semantic Apple grounds paired with your `\(swiftuiDefaults.accentStrategy)` accent strategy, verified ≥4.5:1 across Light, Dark, and Elevated Dark.
        - **`typeset`:** Pair Dynamic Type with `.fontDesign(.\(swiftuiDefaults.fontDesign))` and `.\(swiftuiDefaults.symbolWeight)` SF Symbols (`.\(swiftuiDefaults.symbolRendering)`).
        - **`feel`:** Apply `\(swiftuiDefaults.springProfile)` spring choreography and `\(swiftuiDefaults.hapticProfile)` `.sensoryFeedback` with full `Reduce Motion` parity.
        - **`distill`:** Cut decorative chrome that weakens this Soul's core ethos.
        - **`clarify`:** Keep button and empty-state microcopy aligned with your studio voice and Apple HIG clarity.

        ## Signature Moment Archetypes
        - Describe 1–2 hero interactions or visual canvases that feel authentically yours (kept strictly within the max-2 Signature Moment budget).

        ## Anti-Caricature Guardrails (What This Is *Not*)
        - Do **NOT** break the Native Floor (`List(.insetGrouped)`, semantic Dark/Elevated Dark surfaces, WCAG AA contrast, AX2/AX3 Dynamic Type, or VoiceOver clarity).
        - Add 1–2 clichés or over-styling traps this Original explicitly refuses.

        ## Critique Lens ("Does this feel true to \(name)?")
        1. Does this screen feel unmistakably coherent with our ethos without inventing non-native chrome?
        2. Are accent color, typography, and spacing working together cleanly at Default and AX2 Dynamic Type?
        3. What single detail could be removed or refined to make this feel twice as intentional?
        """

        try markdown.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL.path
    }

    @discardableResult
    public static func composeBlend(
        primary: SoulDefinition,
        primaryWeight: Double,
        secondary: SoulDefinition,
        secondaryWeight: Double,
        saveAsID rawID: String,
        displayName: String? = nil,
        secondaryRole: String? = nil,
        in projectRoot: String,
        global: Bool = false,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path
    ) throws -> String {
        let id = sanitizeID(rawID)
        guard !id.isEmpty else {
            throw SoulCatalogError.invalidID(rawID)
        }

        let total = max(primaryWeight + secondaryWeight, 0.0001)
        let pPct = Int(((primaryWeight / total) * 100).rounded())
        let sPct = 100 - pPct
        let name = displayName ?? "\(primary.name) × \(secondary.name)"
        let role = secondaryRole ?? "warmth, iconography, and micro-craft flourishes"
        let blendedAxes = SoulAxes.blend(
            primary.axes,
            primaryWeight: primaryWeight,
            secondary.axes,
            secondaryWeight: secondaryWeight
        )
        let companies = Array(NSOrderedSet(array: primary.companies + secondary.companies)) as? [String] ?? []
        let knownFor = "\(pPct)% \(primary.name) + \(sPct)% \(secondary.name)"
        let lineage = "Blend — \(primary.name) (\(pPct)%) × \(secondary.name) (\(sPct)%)"

        let dirPath = global
            ? globalSoulsDirectory(homeDirectory: homeDirectory)
            : projectSoulsDirectory(for: projectRoot)
        let dirURL = URL(fileURLWithPath: dirPath)
        try FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        let fileURL = dirURL.appendingPathComponent("\(id).md")

        let companiesYAML = "[" + companies.map { "\"\(escapeYAML($0))\"" }.joined(separator: ", ") + "]"
        let markdown = """
        ---
        schema_version: 1
        id: \(id)
        name: "\(escapeYAML(name))"
        companies: \(companiesYAML)
        known_for: "\(escapeYAML(knownFor))"
        lineage: "\(escapeYAML(lineage))"
        kind: blend
        axes:
          restraint: \(blendedAxes.restraint)
          density: \(blendedAxes.density)
          warmth: \(blendedAxes.warmth)
          playfulness: \(blendedAxes.playfulness)
          motion_expressiveness: \(blendedAxes.motionExpressiveness)
        swiftui_defaults:
          font_design: "\(escapeYAML(primary.swiftuiDefaults.fontDesign))"
          symbol_weight: "\(escapeYAML(primary.swiftuiDefaults.symbolWeight))"
          symbol_rendering: "\(escapeYAML(secondary.swiftuiDefaults.symbolRendering))"
          accent_strategy: "\(escapeYAML(primary.swiftuiDefaults.accentStrategy))"
          spring_profile: "\(escapeYAML(primary.swiftuiDefaults.springProfile))"
          haptic_profile: "\(escapeYAML(primary.swiftuiDefaults.hapticProfile))"
        ---

        # \(name) — \(lineage)

        > **Layer Ownership:** **\(primary.name) (\(pPct)%)** governs structural rhythm, density, and palette restraint; **\(secondary.name) (\(sPct)%)** governs \(role).
        > **Combined Lineage:** \(companies.joined(separator: ", "))

        ## Core Ethos
        Anchor structure and discipline in **\(primary.name)** (`\(primary.id)`) while infusing **\(secondary.name)** (`\(secondary.id)`) selectively into \(role) — never averaging both into generic neutrality, and always honoring the Cupertino Craft Floor.

        ## Pass-Specific Guidance
        - **`shape` & `distill`:** Follow **\(primary.name)** (`\(primary.id)`).
        - **`palette` & `typeset`:** Anchor in **\(primary.name)** (`.\(primary.swiftuiDefaults.fontDesign)` / `\(primary.swiftuiDefaults.accentStrategy)`) with `.\(secondary.swiftuiDefaults.symbolRendering)` icon craft from **\(secondary.name)**.
        - **`feel`, `delight` & `clarify`:** Balance **\(primary.name)**'s `\(primary.swiftuiDefaults.springProfile)` discipline with **\(secondary.name)**'s focus on \(role).

        ## Anti-Caricature Guardrails (What This Is *Not*)
        - Keep Layer A 100% canonical SwiftUI; never mix conflicting idioms from both masters on the same control.
        - Honor all Anti-Caricature Guardrails from both `\(primary.id)` and `\(secondary.id)`.

        ## Critique Lens
        1. Is the primary structure unmistakably disciplined like **\(primary.name)**?
        2. Does **\(secondary.name)**'s influence shine clearly in \(role) without cluttering surrounding chrome?
        3. Do both influences feel like one unified app rather than two competing styles?
        """

        try markdown.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL.path
    }

    public static func validate(
        projectRoot: String,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path,
        standardSoulsDir: String? = nil
    ) -> [SoulValidationIssue] {
        var issues: [SoulValidationIssue] = []
        let allSouls = loadAll(
            projectRoot: projectRoot,
            homeDirectory: homeDirectory,
            standardSoulsDir: standardSoulsDir
        )
        let byID = Dictionary(uniqueKeysWithValues: allSouls.map { ($0.id, $0) })

        // 1. Validate BRAND.md Soul references if present
        let project = ProjectInspector.inspect(path: projectRoot)
        if let brand = project.brandContract {
            if let primary = brand.soul, primary.lowercased() != "pure" {
                let normalized = sanitizeID(primary)
                if byID[normalized] == nil {
                    issues.append(SoulValidationIssue(
                        severity: "error",
                        soulID: primary,
                        filePath: brand.filePath,
                        message: "BRAND.md declares unknown soul '\(primary)'."
                    ))
                }
            }
            for entry in brand.soulBlend {
                let normalized = sanitizeID(entry.id)
                if byID[normalized] == nil {
                    issues.append(SoulValidationIssue(
                        severity: "error",
                        soulID: entry.id,
                        filePath: brand.filePath,
                        message: "BRAND.md soul_blend references unknown soul '\(entry.id)'."
                    ))
                }
                if entry.weight <= 0 || entry.weight > 1 {
                    issues.append(SoulValidationIssue(
                        severity: "warn",
                        soulID: entry.id,
                        filePath: brand.filePath,
                        message: "BRAND.md soul_blend weight \(entry.weight) for '\(entry.id)' should be in (0, 1]."
                    ))
                }
            }
        }

        // 2. Validate on-disk Soul files (project + global + standard if present)
        let dirsToCheck: [(String, SoulSourceScope)] = [
            (projectSoulsDirectory(for: projectRoot), .project),
            (globalSoulsDirectory(homeDirectory: homeDirectory), .global),
        ] + (resolveStandardSoulsDirectory(
            explicit: standardSoulsDir,
            currentDirectory: projectRoot,
            homeDirectory: homeDirectory
        ).map { [($0, .standard)] } ?? [])

        let fm = FileManager.default
        for (dirPath, scope) in dirsToCheck {
            guard fm.fileExists(atPath: dirPath),
                  let entries = try? fm.contentsOfDirectory(
                      at: URL(fileURLWithPath: dirPath),
                      includingPropertiesForKeys: nil,
                      options: [.skipsHiddenFiles]
                  ) else { continue }

            for url in entries where url.pathExtension.lowercased() == "md" {
                let fallbackID = url.deletingPathExtension().lastPathComponent
                guard let content = try? String(contentsOf: url, encoding: .utf8) else {
                    issues.append(SoulValidationIssue(
                        severity: "error",
                        soulID: fallbackID,
                        filePath: url.path,
                        message: "Could not read Soul file."
                    ))
                    continue
                }
                guard let parsed = parse(markdown: content, fallbackID: fallbackID, scope: scope, filePath: url.path) else {
                    issues.append(SoulValidationIssue(
                        severity: "error",
                        soulID: fallbackID,
                        filePath: url.path,
                        message: "Missing or invalid YAML frontmatter."
                    ))
                    continue
                }
                if parsed.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    issues.append(SoulValidationIssue(
                        severity: "error",
                        soulID: parsed.id,
                        filePath: url.path,
                        message: "Missing 'name' in frontmatter."
                    ))
                }
                if parsed.kind == .standard && parsed.companies.isEmpty {
                    issues.append(SoulValidationIssue(
                        severity: "warn",
                        soulID: parsed.id,
                        filePath: url.path,
                        message: "Standard Soul should list 'companies' in frontmatter."
                    ))
                }
                if !parsed.markdownBody.lowercased().contains("anti-caricature") {
                    issues.append(SoulValidationIssue(
                        severity: "warn",
                        soulID: parsed.id,
                        filePath: url.path,
                        message: "Missing 'Anti-Caricature Guardrails' section to protect the Cupertino Craft Floor."
                    ))
                }
            }
        }

        return issues
    }

    public static func parseBlendSpec(_ spec: String) throws -> (id: String, weight: Double?) {
        let trimmed = spec.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw SoulCatalogError.invalidBlendSpec(spec)
        }
        let parts = trimmed.split(separator: ":", maxSplits: 1).map(String.init)
        let id = sanitizeID(parts[0])
        guard !id.isEmpty else {
            throw SoulCatalogError.invalidBlendSpec(spec)
        }
        if parts.count == 1 {
            return (id, nil)
        }
        let rawWeight = parts[1].replacingOccurrences(of: "%", with: "").trimmingCharacters(in: .whitespaces)
        guard let numeric = Double(rawWeight), numeric > 0 else {
            throw SoulCatalogError.invalidBlendSpec(spec)
        }
        return (id, numeric)
    }

    // MARK: - Private YAML / Markdown Helpers

    private static func escapeYAML(_ raw: String) -> String {
        raw.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    private static func renderSoulFrontmatterBlock(primaryID: String, blend: [SoulBlendEntry]) -> String {
        var lines = ["soul: \"\(escapeYAML(primaryID))\""]
        if !blend.isEmpty {
            lines.append("soul_blend:")
            for item in blend {
                lines.append("  - id: \"\(escapeYAML(item.id))\"")
                lines.append(String(format: "    weight: %.2f", item.weight))
                if let role = item.role, !role.isEmpty {
                    lines.append("    role: \"\(escapeYAML(role))\"")
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    private static func upsertSoulInMarkdown(_ markdown: String, soulBlock: String) -> String {
        let normalized = markdown.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")

        guard lines.first?.trimmingCharacters(in: .whitespaces) == "---",
              let closingIndex = lines.dropFirst().firstIndex(where: {
                  $0.trimmingCharacters(in: .whitespaces) == "---"
              }) else {
            return """
            ---
            schema_version: 1
            \(soulBlock)
            ---

            \(normalized)
            """
        }

        let frontmatterLines = Array(lines[1..<closingIndex])
        let restLines = Array(lines[closingIndex...])
        var filtered: [String] = []
        var skippingSoulBlendBlock = false
        var insertionIndex: Int?

        for line in frontmatterLines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let isIndented = line.hasPrefix(" ") || line.hasPrefix("\t")

            if skippingSoulBlendBlock {
                if isIndented || trimmed.isEmpty {
                    continue
                }
                skippingSoulBlendBlock = false
            }

            if !isIndented && trimmed.hasPrefix("soul:") {
                if insertionIndex == nil { insertionIndex = filtered.count }
                continue
            }
            if !isIndented && trimmed.hasPrefix("soul_blend:") {
                if insertionIndex == nil { insertionIndex = filtered.count }
                skippingSoulBlendBlock = true
                continue
            }
            if !isIndented && trimmed.hasPrefix("# soul_blend:") {
                continue
            }
            filtered.append(line)
        }

        let insertAt: Int
        if let idx = insertionIndex {
            insertAt = idx
        } else if let neighborsIdx = filtered.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix("cupertino_neighbors:") }) {
            insertAt = neighborsIdx + 1
        } else {
            insertAt = filtered.count
        }

        let blockLines = soulBlock.components(separatedBy: "\n")
        filtered.insert(contentsOf: blockLines, at: insertAt)

        return (["---"] + filtered + restLines).joined(separator: "\n")
    }

    // MARK: - Embedded Fallback Standards (Zero-Dependency Standalone CLI Support)

    public static let builtInFallbackStandards: [SoulDefinition] = [
        SoulDefinition(
            id: "jony-ive",
            name: "Jony Ive",
            companies: ["Apple", "LoveFrom"],
            knownFor: "iMac, iPod, iPhone, MacBook Air, Apple Watch, iOS 7, LoveFrom",
            lineage: "Cupertino Industrial Craft — Optical Precision & Deference",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 9, density: 4, warmth: 6, playfulness: 3, motionExpressiveness: 8),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "default", symbolWeight: "regular", symbolRendering: "hierarchical", accentStrategy: "luminous-restrained-tint", springProfile: "fluid", hapticProfile: "subtle"),
            markdownBody: "Optical precision, concentric geometry, luminous Liquid Glass depth, and quiet deference to user content."
        ),
        SoulDefinition(
            id: "dieter-rams",
            name: "Dieter Rams",
            companies: ["Braun", "Vitsœ"],
            knownFor: "SK 4 Phonosuper, T3 Pocket Radio, ET 66 Calculator, 606 Universal Shelving, Ten Principles of Good Design",
            lineage: "Braun / Ulm Functionalism — Less, but better",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 10, density: 5, warmth: 4, playfulness: 2, motionExpressiveness: 3),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "default", symbolWeight: "regular", symbolRendering: "monochrome", accentStrategy: "single-functional-signal", springProfile: "crisp", hapticProfile: "mechanical"),
            markdownBody: "Functional honesty ('Less, but better'): calm neutral grounds, single purposeful signal accent, zero ornament, crisp mechanical feel."
        ),
        SoulDefinition(
            id: "mies-van-der-rohe",
            name: "Ludwig Mies van der Rohe",
            companies: ["Bauhaus", "Illinois Institute of Technology"],
            knownFor: "Barcelona Pavilion, Villa Tugendhat, Farnsworth House, Seagram Building, 'Less is more', 'God is in the details'",
            lineage: "International Style Architecture — Structural Proportion & Negative Space",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 10, density: 2, warmth: 3, playfulness: 1, motionExpressiveness: 2),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "default", symbolWeight: "light", symbolRendering: "monochrome", accentStrategy: "architectural-monochrome", springProfile: "crisp", hapticProfile: "minimal"),
            markdownBody: "Architectural proportion, generous negative space, disciplined alignment, and calm monochrome poise."
        ),
        SoulDefinition(
            id: "matias-duarte",
            name: "Matias Duarte",
            companies: ["Danger", "Palm", "Google"],
            knownFor: "Danger Hiptop (Sidekick), Palm webOS (Card Metaphor), Android Holo, Google Material Design",
            lineage: "Tactile Digital Surfaces — Expressive Color & Meaningful Motion",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 6, density: 5, warmth: 8, playfulness: 7, motionExpressiveness: 9),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "default", symbolWeight: "medium", symbolRendering: "hierarchical", accentStrategy: "expressive-tonal-palette", springProfile: "lively", hapticProfile: "expressive"),
            markdownBody: "Tactile humanity, expressive high-contrast tonal palettes, and choreographed spatial continuity — expressed 100% natively in SwiftUI."
        ),
        SoulDefinition(
            id: "susan-kare",
            name: "Susan Kare",
            companies: ["Apple", "NeXT", "Facebook", "Pinterest", "Niantic"],
            knownFor: "Original Macintosh icons (Happy Mac, Lasso, Paint Bucket, Command ⌘), Chicago & Geneva typefaces, Windows Solitaire cards",
            lineage: "Iconic Humanism — Warm Clarity & Memorable Silhouettes",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 7, density: 5, warmth: 10, playfulness: 8, motionExpressiveness: 6),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "rounded", symbolWeight: "medium", symbolRendering: "hierarchical", accentStrategy: "friendly-clear-accent", springProfile: "lively", hapticProfile: "subtle"),
            markdownBody: "Warm human charm, unmistakable silhouette iconography, and welcoming plain-spoken empty states."
        ),
        SoulDefinition(
            id: "massimo-vignelli",
            name: "Massimo Vignelli",
            companies: ["Unimark International", "Vignelli Associates"],
            knownFor: "New York City Subway Map & Signage, American Airlines identity, Bloomingdale's, Knoll, National Park Service Unigrid",
            lineage: "Modernist Editorial & Wayfinding — Grid Discipline & Typographic Authority",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 9, density: 6, warmth: 4, playfulness: 2, motionExpressiveness: 3),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "default", symbolWeight: "semibold", symbolRendering: "monochrome", accentStrategy: "high-contrast-editorial-signal", springProfile: "crisp", hapticProfile: "subtle"),
            markdownBody: "Disciplined modernist wayfinding grid, 2–3 decisive type tiers, and high-contrast polarity with one authoritative editorial signal color."
        ),
        SoulDefinition(
            id: "kenya-hara",
            name: "Kenya Hara",
            companies: ["MUJI", "Nippon Design Center"],
            knownFor: "MUJI Art Direction & Identity, Designing Design, White, Tokyo 2020 / Expo Signage, House Vision",
            lineage: "Japanese Emptiness (Ku) — Calm Humility & Receptive Space",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 10, density: 2, warmth: 7, playfulness: 2, motionExpressiveness: 4),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "serif", symbolWeight: "light", symbolRendering: "monochrome", accentStrategy: "quiet-organic-neutral", springProfile: "weighted", hapticProfile: "minimal"),
            markdownBody: "Emptiness (ku) as a receptive vessel: calm organic breathing room, zero visual urgency, and serene editorial restraint."
        ),
        SoulDefinition(
            id: "jesper-kouthoofd",
            name: "Jesper Kouthoofd",
            companies: ["Teenage Engineering", "Acne"],
            knownFor: "OP-1 Field Synthesizer, OP-XY, Pocket Operators, Playdate (with Panic), Rabbit R1 industrial design",
            lineage: "Playful Precision Instrument — Tactile Telemetry & Mechanical Joy",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 7, density: 7, warmth: 6, playfulness: 8, motionExpressiveness: 7),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "monospaced", symbolWeight: "regular", symbolRendering: "monochrome", accentStrategy: "instrument-telemetry-accents", springProfile: "crisp", hapticProfile: "mechanical"),
            markdownBody: "Playful pocket-instrument precision: crisp monospaced/tabular telemetry, mechanical haptic detents, and joyful Signature Moments."
        ),
        SoulDefinition(
            id: "edward-tufte",
            name: "Edward Tufte",
            companies: ["Yale University", "Graphics Press"],
            knownFor: "The Visual Display of Quantitative Information, Envisioning Information, Sparklines, Data-Ink Ratio, Small Multiples",
            lineage: "Analytical Information Design — High Data-Ink Ratio & Zero Chartjunk",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 9, density: 8, warmth: 4, playfulness: 2, motionExpressiveness: 3),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "default", symbolWeight: "regular", symbolRendering: "monochrome", accentStrategy: "semantic-data-highlight", springProfile: "crisp", hapticProfile: "minimal"),
            markdownBody: "Maximize the data-ink ratio: erase chartjunk, align figures with .monospacedDigit(), and present sparklines and small multiples clearly."
        ),
        SoulDefinition(
            id: "bill-atkinson",
            name: "Bill Atkinson",
            companies: ["Apple", "General Magic"],
            knownFor: "Apple Lisa, Macintosh QuickDraw, MacPaint, HyperCard, Magic Cap — menu bar, pull-down menus, direct manipulation",
            lineage: "Direct Manipulation Software Craft — Immediate, Fluid, Joyful Tools",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 7, density: 5, warmth: 8, playfulness: 7, motionExpressiveness: 8),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "default", symbolWeight: "regular", symbolRendering: "hierarchical", accentStrategy: "immediate-tool-focus", springProfile: "fluid", hapticProfile: "subtle"),
            markdownBody: "Direct manipulation that disappears into your hands: zero unnecessary modals, 120fps responsiveness, and fearless universal Undo."
        ),
        SoulDefinition(
            id: "charles-and-ray-eames",
            name: "Charles & Ray Eames",
            companies: ["Eames Office", "Herman Miller", "Vitra"],
            knownFor: "Eames Lounge Chair & Ottoman, Molded Plywood & Plastic Chairs, Eames House, Powers of Ten, Mathematica",
            lineage: "Warm Mid-Century Humanism — Honest Materials & Everyday Joy",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 7, density: 4, warmth: 10, playfulness: 7, motionExpressiveness: 6),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "rounded", symbolWeight: "regular", symbolRendering: "hierarchical", accentStrategy: "warm-honest-palette", springProfile: "weighted", hapticProfile: "subtle"),
            markdownBody: "Hospitable mid-century warmth: welcoming flows, honest materials, approachable color, and serious craft wrapped in everyday joy."
        ),
        SoulDefinition(
            id: "don-norman",
            name: "Don Norman",
            companies: ["Apple", "Nielsen Norman Group", "UC San Diego"],
            knownFor: "The Design of Everyday Things, coining 'User Experience' (UX) as Apple Fellow, Affordances, Signifiers & Conceptual Models",
            lineage: "Human-Centered Cognitive Clarity — Unmistakable Signifiers & Zero Mystery",
            kind: .standard,
            scope: .embedded,
            axes: SoulAxes(restraint: 8, density: 5, warmth: 7, playfulness: 3, motionExpressiveness: 5),
            swiftuiDefaults: SoulSwiftUIDefaults(fontDesign: "default", symbolWeight: "regular", symbolRendering: "hierarchical", accentStrategy: "clear-signifier-tint", springProfile: "crisp", hapticProfile: "subtle"),
            markdownBody: "Zero Norman Doors: unmistakable interactive signifiers, natural mapping, immediate feedback, and stress-free error recovery."
        ),
    ]
}
