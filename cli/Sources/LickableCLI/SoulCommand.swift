import ArgumentParser
import Foundation
import LickableCore

struct SoulCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "soul",
        abstract: "Browse designer Standards, blend influences, or compose custom Original Souls for a project.",
        subcommands: [
            ListSouls.self,
            ShowSoul.self,
            UseSoul.self,
            BlendSoul.self,
            ComposeSoul.self,
            ValidateSouls.self,
        ],
        defaultSubcommand: ListSouls.self
    )
}

extension SoulCommand {
    struct ListSouls: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "list",
            abstract: "List all built-in designer Standards and custom Originals (project & global)."
        )

        @Argument(help: "Path to project directory (defaults to current directory).")
        var path: String = "."

        @Flag(name: .long, help: "Emit structured JSON output.")
        var json: Bool = false

        @Flag(name: .long, help: "Show only built-in Standards.")
        var standardsOnly: Bool = false

        @Flag(name: .long, help: "Show only custom Originals and saved Blends.")
        var originalsOnly: Bool = false

        @Option(name: .long, help: "Optional explicit directory for built-in Standard Soul files.")
        var soulsDir: String?

        struct ListOutputDTO: Codable {
            let project: String
            let activeSoul: String?
            let activeBlend: [SoulBlendEntry]
            let souls: [SoulSummaryDTO]
        }

        struct SoulSummaryDTO: Codable {
            let id: String
            let name: String
            let companies: [String]
            let knownFor: String
            let lineage: String
            let kind: String
            let scope: String
            let active: Bool
            let filePath: String?
            let axes: SoulAxes
            let swiftuiDefaults: SoulSwiftUIDefaults
        }

        func run() async throws {
            let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
            let project = ProjectInspector.inspect(path: resolvedPath)
            let activeID = project.brandContract?.soul.map { SoulCatalog.sanitizeID($0) }
            let activeBlend = project.brandContract?.soulBlend ?? []

            var souls = SoulCatalog.loadAll(projectRoot: project.rootPath, standardSoulsDir: soulsDir)
            if standardsOnly {
                souls = souls.filter { $0.kind == .standard }
            } else if originalsOnly {
                souls = souls.filter { $0.kind != .standard }
            }

            let dtos = souls.map { s in
                SoulSummaryDTO(
                    id: s.id,
                    name: s.name,
                    companies: s.companies,
                    knownFor: s.knownFor,
                    lineage: s.lineage,
                    kind: s.kind.rawValue,
                    scope: s.scope.rawValue,
                    active: activeID == s.id,
                    filePath: s.filePath,
                    axes: s.axes,
                    swiftuiDefaults: s.swiftuiDefaults
                )
            }

            if json {
                let payload = ListOutputDTO(
                    project: project.appName,
                    activeSoul: project.brandContract?.soul,
                    activeBlend: activeBlend,
                    souls: dtos
                )
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let data = try encoder.encode(payload)
                if let str = String(data: data, encoding: .utf8) {
                    print(str)
                }
                return
            }

            let standards = dtos.filter { $0.kind == SoulKind.standard.rawValue }
            let originals = dtos.filter { $0.kind != SoulKind.standard.rawValue }

            print("# Lickable Souls")
            print("")
            let activeLabel: String
            if let active = project.brandContract?.soul, !active.isEmpty {
                if activeBlend.isEmpty {
                    activeLabel = "`\(active)`"
                } else {
                    let blendDesc = activeBlend.map { "`\($0.id)` (\(Int(($0.weight * 100).rounded()))%)" }.joined(separator: ", ")
                    activeLabel = "`\(active)` + blend \(blendDesc)"
                }
            } else {
                activeLabel = "`pure` (Pure Cupertino Craft Floor)"
            }
            print("- **Project:** `\(project.appName)` · **Active Soul:** \(activeLabel)")
            print("- **Catalog:** \(standards.count) Standards · \(originals.count) Originals")
            print("")

            if !standards.isEmpty {
                print("## Standards (Built-In Master Designers)")
                print("")
                for s in standards {
                    let badge = s.active ? " [ACTIVE]" : ""
                    let companiesText = s.companies.isEmpty ? "" : " — \(s.companies.joined(separator: ", "))"
                    print("- **`\(s.id)`** (**\(s.name)**\(companiesText))\(badge)")
                    if !s.knownFor.isEmpty {
                        print("  Known for: \(s.knownFor)")
                    }
                    print("  \(s.lineage) · Axes: R:\(s.axes.restraint) D:\(s.axes.density) W:\(s.axes.warmth) P:\(s.axes.playfulness) M:\(s.axes.motionExpressiveness)")
                }
                print("")
            }

            if !originals.isEmpty {
                print("## Originals (Project & Personal House Styles)")
                print("")
                for s in originals {
                    let badge = s.active ? " [ACTIVE]" : ""
                    print("- **`\(s.id)`** (**\(s.name)** · `\(s.scope)` · `\(s.kind)`)\(badge)")
                    if !s.knownFor.isEmpty {
                        print("  Known for: \(s.knownFor)")
                    }
                    print("  \(s.lineage) · Axes: R:\(s.axes.restraint) D:\(s.axes.density) W:\(s.axes.warmth) P:\(s.axes.playfulness) M:\(s.axes.motionExpressiveness)")
                }
                print("")
            }

            print("_Tip: Run `lickable soul show <id>` for full guidance, `lickable soul use <id>` to apply, or `lickable soul compose <id>` to author an Original._")
        }
    }

    struct ShowSoul: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "show",
            abstract: "Display full philosophy, SwiftUI defaults, anti-caricature guardrails, and critique lens for a Soul."
        )

        @Argument(help: "Soul ID (e.g., dieter-rams, jony-ive, or custom Original ID).")
        var id: String

        @Argument(help: "Path to project directory (defaults to current directory).")
        var path: String = "."

        @Flag(name: .long, help: "Emit structured JSON output.")
        var json: Bool = false

        @Option(name: .long, help: "Optional explicit directory for built-in Standard Soul files.")
        var soulsDir: String?

        func run() async throws {
            let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
            let project = ProjectInspector.inspect(path: resolvedPath)
            guard let soul = SoulCatalog.resolve(id: id, projectRoot: project.rootPath, standardSoulsDir: soulsDir) else {
                throw SoulCatalogError.unknownSoul(id)
            }

            if json {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let data = try encoder.encode(soul)
                if let str = String(data: data, encoding: .utf8) {
                    print(str)
                }
                return
            }

            print("# Soul: \(soul.name) (`\(soul.id)`)")
            print("")
            print("- **Kind:** `\(soul.kind.rawValue)` (`\(soul.scope.rawValue)`)")
            if !soul.companies.isEmpty {
                print("- **Companies:** \(soul.companies.joined(separator: ", "))")
            }
            if !soul.knownFor.isEmpty {
                print("- **Known For:** \(soul.knownFor)")
            }
            if !soul.lineage.isEmpty {
                print("- **Lineage:** \(soul.lineage)")
            }
            if let filePath = soul.filePath {
                print("- **Source:** `\(filePath)`")
            }
            print("- **Axes (1–10):** Restraint \(axisBar(soul.axes.restraint)) · Density \(axisBar(soul.axes.density)) · Warmth \(axisBar(soul.axes.warmth)) · Playfulness \(axisBar(soul.axes.playfulness)) · Motion \(axisBar(soul.axes.motionExpressiveness))")
            print("- **SwiftUI Defaults:** `.fontDesign(.\(soul.swiftuiDefaults.fontDesign))` · symbols `.\(soul.swiftuiDefaults.symbolWeight)` / `.\(soul.swiftuiDefaults.symbolRendering)` · accent `\(soul.swiftuiDefaults.accentStrategy)` · springs `\(soul.swiftuiDefaults.springProfile)` · haptics `\(soul.swiftuiDefaults.hapticProfile)`")
            if !soul.markdownBody.isEmpty {
                print("")
                print(soul.markdownBody)
            }
        }

        private func axisBar(_ value: Int) -> String {
            let filled = String(repeating: "█", count: value)
            let empty = String(repeating: "░", count: max(0, 10 - value))
            return "`\(filled)\(empty)` (\(value)/10)"
        }
    }

    struct UseSoul: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "use",
            abstract: "Set the project's active Design Soul in BRAND.md (use 'pure' for pure Cupertino Craft Floor)."
        )

        @Argument(help: "Soul ID (e.g., dieter-rams, jony-ive, pure, or custom Original ID).")
        var id: String

        @Argument(help: "Path to project directory (defaults to current directory).")
        var path: String = "."

        @Option(name: .long, help: "Optional explicit directory for built-in Standard Soul files.")
        var soulsDir: String?

        func run() async throws {
            let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
            let project = ProjectInspector.inspect(path: resolvedPath)
            let normalized = SoulCatalog.sanitizeID(id)
            guard !normalized.isEmpty else {
                throw SoulCatalogError.invalidID(id)
            }

            if normalized != "pure" {
                guard SoulCatalog.resolve(id: normalized, projectRoot: project.rootPath, standardSoulsDir: soulsDir) != nil else {
                    throw SoulCatalogError.unknownSoul(id)
                }
            }

            let brandPath = try SoulCatalog.applyToBrand(primaryID: normalized, blend: [], in: project.rootPath)
            if normalized == "pure" {
                print("Set active Soul to `pure` (Pure Cupertino Craft Floor) in `\(brandPath)`.")
            } else if let soul = SoulCatalog.resolve(id: normalized, projectRoot: project.rootPath, standardSoulsDir: soulsDir) {
                print("Applied Soul `\(soul.id)` (**\(soul.name)** — \(soul.companies.joined(separator: ", "))) to `\(brandPath)`.")
            }
        }
    }

    struct BlendSoul: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "blend",
            abstract: "Blend a primary Soul with a secondary Soul (e.g., `lickable soul blend dieter-rams:75 susan-kare:25`)."
        )

        @Argument(help: "Primary Soul spec: '<id>' or '<id>:<weight>' (e.g., 'dieter-rams:75').")
        var primary: String

        @Argument(help: "Secondary Soul spec: '<id>' or '<id>:<weight>' (e.g., 'susan-kare:25').")
        var secondary: String

        @Argument(help: "Path to project directory (defaults to current directory).")
        var path: String = "."

        @Option(name: .long, help: "Explicit craft role owned by the secondary Soul (e.g., 'iconography & empty-state warmth').")
        var role: String?

        @Option(name: .long, help: "Optionally save this blend as a reusable Original Soul file with this ID.")
        var saveAs: String?

        @Option(name: .long, help: "Display name when saving via --save-as.")
        var name: String?

        @Flag(name: .long, help: "When using --save-as, save into ~/.config/lickable/souls instead of .lickable/souls.")
        var global: Bool = false

        @Option(name: .long, help: "Optional explicit directory for built-in Standard Soul files.")
        var soulsDir: String?

        func run() async throws {
            let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
            let project = ProjectInspector.inspect(path: resolvedPath)

            let parsedPrimary = try SoulCatalog.parseBlendSpec(primary)
            let parsedSecondary = try SoulCatalog.parseBlendSpec(secondary)

            guard let primarySoul = SoulCatalog.resolve(id: parsedPrimary.id, projectRoot: project.rootPath, standardSoulsDir: soulsDir) else {
                throw SoulCatalogError.unknownSoul(parsedPrimary.id)
            }
            guard let secondarySoul = SoulCatalog.resolve(id: parsedSecondary.id, projectRoot: project.rootPath, standardSoulsDir: soulsDir) else {
                throw SoulCatalogError.unknownSoul(parsedSecondary.id)
            }

            let rawW1 = parsedPrimary.weight ?? 70.0
            let rawW2 = parsedSecondary.weight ?? 30.0
            let total = rawW1 + rawW2
            let normalizedSecondaryWeight = rawW2 / total
            let pPct = Int(((rawW1 / total) * 100).rounded())
            let sPct = 100 - pPct

            if let saveID = saveAs {
                let savedPath = try SoulCatalog.composeBlend(
                    primary: primarySoul,
                    primaryWeight: rawW1,
                    secondary: secondarySoul,
                    secondaryWeight: rawW2,
                    saveAsID: saveID,
                    displayName: name,
                    secondaryRole: role,
                    in: project.rootPath,
                    global: global
                )
                let cleanID = SoulCatalog.sanitizeID(saveID)
                let brandPath = try SoulCatalog.applyToBrand(primaryID: cleanID, blend: [], in: project.rootPath)
                print("Saved blended Soul `\(cleanID)` (\(pPct)% \(primarySoul.name) × \(sPct)% \(secondarySoul.name)) to `\(savedPath)` and activated it in `\(brandPath)`.")
            } else {
                let entry = SoulBlendEntry(
                    id: secondarySoul.id,
                    weight: normalizedSecondaryWeight,
                    role: role ?? "warmth, iconography, and micro-craft flourishes"
                )
                let brandPath = try SoulCatalog.applyToBrand(
                    primaryID: primarySoul.id,
                    blend: [entry],
                    in: project.rootPath
                )
                print("Blended `\(primarySoul.id)` (\(pPct)%) + `\(secondarySoul.id)` (\(sPct)%) in `\(brandPath)`.")
            }
        }
    }

    struct ComposeSoul: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "compose",
            abstract: "Scaffold a custom Original Soul file in .lickable/souls/ (or ~/.config/lickable/souls/ with --global)."
        )

        @Argument(help: "Slug ID for your Original Soul (e.g., 'nordic-workshop').")
        var id: String

        @Argument(help: "Path to project directory (defaults to current directory).")
        var path: String = "."

        @Option(name: .long, help: "Human-readable display name (defaults to capitalized ID).")
        var name: String?

        @Option(name: .long, help: "Comma-separated studios, products, or inspirations.")
        var companies: String?

        @Option(name: .long, help: "What this aesthetic is known for or inspired by.")
        var knownFor: String = ""

        @Option(name: .long, help: "Short aesthetic lineage tagline.")
        var lineage: String = "Custom Studio Original"

        @Option(name: .long, help: "2–3 sentence core ethos.")
        var ethos: String?

        @Option(name: .long, help: "Restraint axis (1–10).")
        var restraint: Int = 8

        @Option(name: .long, help: "Density axis (1–10).")
        var density: Int = 5

        @Option(name: .long, help: "Warmth axis (1–10).")
        var warmth: Int = 6

        @Option(name: .long, help: "Playfulness axis (1–10).")
        var playfulness: Int = 4

        @Option(name: .long, help: "Motion expressiveness axis (1–10).")
        var motion: Int = 5

        @Option(name: .long, help: "SwiftUI .fontDesign default: default, serif, rounded, or monospaced.")
        var fontDesign: String = "default"

        @Option(name: .long, help: "SF Symbol weight default: light, regular, medium, or semibold.")
        var symbolWeight: String = "regular"

        @Option(name: .long, help: "SF Symbol rendering mode: monochrome, hierarchical, or palette.")
        var symbolRendering: String = "hierarchical"

        @Option(name: .long, help: "Accent strategy label (e.g., single-functional-signal, warm-honest-palette).")
        var accentStrategy: String = "single-cohesive-accent"

        @Option(name: .long, help: "Spring profile: crisp, fluid, weighted, or lively.")
        var springProfile: String = "fluid"

        @Option(name: .long, help: "Haptic profile: minimal, subtle, mechanical, or expressive.")
        var hapticProfile: String = "subtle"

        @Flag(name: .long, help: "Save globally in ~/.config/lickable/souls/ to reuse across all projects.")
        var global: Bool = false

        @Flag(name: .long, help: "Immediately activate this new Original Soul in BRAND.md.")
        var use: Bool = false

        func run() async throws {
            let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
            let project = ProjectInspector.inspect(path: resolvedPath)
            let cleanID = SoulCatalog.sanitizeID(id)
            guard !cleanID.isEmpty else {
                throw SoulCatalogError.invalidID(id)
            }

            let displayName = name ?? cleanID
                .split(separator: "-")
                .map { $0.capitalized }
                .joined(separator: " ")

            let companyList: [String] = (companies ?? "")
                .split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            let filePath = try SoulCatalog.composeOriginal(
                id: cleanID,
                name: displayName,
                companies: companyList,
                knownFor: knownFor,
                lineage: lineage,
                axes: SoulAxes(
                    restraint: restraint,
                    density: density,
                    warmth: warmth,
                    playfulness: playfulness,
                    motionExpressiveness: motion
                ),
                swiftuiDefaults: SoulSwiftUIDefaults(
                    fontDesign: fontDesign,
                    symbolWeight: symbolWeight,
                    symbolRendering: symbolRendering,
                    accentStrategy: accentStrategy,
                    springProfile: springProfile,
                    hapticProfile: hapticProfile
                ),
                ethos: ethos,
                in: project.rootPath,
                global: global
            )

            print("Created Original Soul `\(cleanID)` (**\(displayName)**) at `\(filePath)`.")
            if use {
                let brandPath = try SoulCatalog.applyToBrand(primaryID: cleanID, blend: [], in: project.rootPath)
                print("Activated `\(cleanID)` in `\(brandPath)`.")
            }
        }
    }

    struct ValidateSouls: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "validate",
            abstract: "Validate BRAND.md Soul references and all local, global, and Standard Soul files."
        )

        @Argument(help: "Path to project directory (defaults to current directory).")
        var path: String = "."

        @Flag(name: .long, help: "Emit structured JSON output.")
        var json: Bool = false

        @Flag(name: .long, help: "Exit with non-zero status on errors (or warnings).")
        var strict: Bool = false

        @Option(name: .long, help: "Optional explicit directory for built-in Standard Soul files.")
        var soulsDir: String?

        struct ValidationReportDTO: Codable {
            let project: String
            let valid: Bool
            let issueCount: Int
            let issues: [SoulValidationIssue]
        }

        func run() async throws {
            let resolvedPath = URL(fileURLWithPath: path).standardizedFileURL.path
            let project = ProjectInspector.inspect(path: resolvedPath)
            let issues = SoulCatalog.validate(projectRoot: project.rootPath, standardSoulsDir: soulsDir)
            let errors = issues.filter { $0.severity == "error" }
            let valid = strict ? issues.isEmpty : errors.isEmpty

            if json {
                let payload = ValidationReportDTO(
                    project: project.appName,
                    valid: valid,
                    issueCount: issues.count,
                    issues: issues
                )
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let data = try encoder.encode(payload)
                if let str = String(data: data, encoding: .utf8) {
                    print(str)
                }
            } else if issues.isEmpty {
                print("✓ All Souls and BRAND.md references are valid for `\(project.appName)`.")
            } else {
                print("# Soul Validation — \(project.appName)")
                print("")
                for issue in issues {
                    let loc = issue.filePath.map { " (`\($0)`)" } ?? ""
                    print("- [\(issue.severity.uppercased())] `\(issue.soulID)`\(loc): \(issue.message)")
                }
            }

            if !valid {
                throw ExitCode.failure
            }
        }
    }
}
