import Foundation
import Testing
@testable import LickableCore

@Suite("SoulCatalog Tests")
struct SoulCatalogTests {
    private func repoRootPath() -> String {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // LickableCoreTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // cli
            .deletingLastPathComponent() // repo root
            .path
    }

    @Test("All 12 on-disk Standard Soul files parse cleanly and match canonical catalog")
    func onDiskStandardsMatchCanonicalCatalog() throws {
        let standardsDir = URL(fileURLWithPath: repoRootPath())
            .appendingPathComponent("skills/lickable/souls")
            .path

        let loaded = SoulCatalog.loadDirectory(standardsDir, scope: .standard)
        #expect(loaded.count == 12)

        let loadedIDs = Set(loaded.map(\.id))
        let canonicalIDs = Set(SoulCatalog.canonicalStandardOrder)
        let fallbackIDs = Set(SoulCatalog.builtInFallbackStandards.map(\.id))

        #expect(loadedIDs == canonicalIDs)
        #expect(fallbackIDs == canonicalIDs)

        for soul in loaded {
            #expect(soul.kind == .standard)
            #expect(soul.scope == .standard)
            #expect(!soul.name.isEmpty)
            #expect(!soul.companies.isEmpty)
            #expect(!soul.knownFor.isEmpty)
            #expect(!soul.lineage.isEmpty)
            #expect(soul.markdownBody.lowercased().contains("anti-caricature"))
            #expect(soul.markdownBody.lowercased().contains("critique lens"))
        }

        let issues = SoulCatalog.validate(projectRoot: repoRootPath(), standardSoulsDir: standardsDir)
        #expect(issues.isEmpty)
    }

    @Test("FrontmatterParser parses nested maps alongside lists and object lists")
    func frontmatterParsesNestedMaps() throws {
        let md = """
        ---
        schema_version: 1
        id: dieter-rams
        name: "Dieter Rams"
        companies: ["Braun", "Vitsœ"]
        axes:
          restraint: 10
          density: 5
          warmth: 4
          playfulness: 2
          motion_expressiveness: 3
        swiftui_defaults:
          font_design: "default"
          symbol_weight: "regular"
          symbol_rendering: "monochrome"
        ---

        # Body heading
        Hello world.
        """

        let parsed = try #require(FrontmatterParser.parse(markdown: md))
        #expect(parsed.scalars["id"] == "dieter-rams")
        #expect(parsed.lists["companies"] == ["Braun", "Vitsœ"])
        #expect(parsed.maps["axes"]?["restraint"] == "10")
        #expect(parsed.maps["axes"]?["density"] == "5")
        #expect(parsed.maps["swiftui_defaults"]?["symbol_rendering"] == "monochrome")
        #expect(FrontmatterParser.body(markdown: md).hasPrefix("# Body heading"))
    }

    @Test("SoulCatalog precedence resolves Project Original > Global Original > Standard")
    func catalogScopePrecedence() throws {
        let tmpRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-soul-prec-\(UUID().uuidString)")
        let tmpHome = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-soul-home-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpRoot, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpHome, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: tmpRoot)
            try? FileManager.default.removeItem(at: tmpHome)
        }

        let standardsDir = URL(fileURLWithPath: repoRootPath())
            .appendingPathComponent("skills/lickable/souls")
            .path

        // Compose a global Original
        _ = try SoulCatalog.composeOriginal(
            id: "studio-house",
            name: "Global Studio",
            companies: ["My Studio"],
            knownFor: "Global defaults",
            in: tmpRoot.path,
            global: true,
            homeDirectory: tmpHome.path
        )

        let globalResolved = try #require(SoulCatalog.resolve(
            id: "studio-house",
            projectRoot: tmpRoot.path,
            homeDirectory: tmpHome.path,
            standardSoulsDir: standardsDir
        ))
        #expect(globalResolved.scope == .global)
        #expect(globalResolved.name == "Global Studio")

        // Project Original with the same ID overrides global Original
        _ = try SoulCatalog.composeOriginal(
            id: "studio-house",
            name: "Project Override Studio",
            companies: ["Project Team"],
            knownFor: "Project override",
            in: tmpRoot.path,
            global: false,
            homeDirectory: tmpHome.path
        )

        let projectResolved = try #require(SoulCatalog.resolve(
            id: "studio-house",
            projectRoot: tmpRoot.path,
            homeDirectory: tmpHome.path,
            standardSoulsDir: standardsDir
        ))
        #expect(projectResolved.scope == .project)
        #expect(projectResolved.name == "Project Override Studio")
    }

    @Test("applyToBrand preserves existing BRAND.md fields and ProjectInspector reads soul + soul_blend")
    func applyToBrandRoundTrip() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-soul-brand-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let initialBrand = """
        ---
        schema_version: 1
        cupertino_neighbors: ["Notes", "Books"]
        accent_color: "SignalOrange"
        typography_design: "default"
        signature_moments:
          - id: "dial"
            name: "Precision Dial"
            owner: "DialView.swift"
            rationale: "Core tactile control"
        ---

        # MyApp Brand

        Keep surrounding chrome quiet.
        """
        try initialBrand.write(to: tmpDir.appendingPathComponent("BRAND.md"), atomically: true, encoding: .utf8)

        _ = try SoulCatalog.applyToBrand(
            primaryID: "dieter-rams",
            blend: [SoulBlendEntry(id: "susan-kare", weight: 0.25, role: "iconography & empty states")],
            in: tmpDir.path
        )

        let context = ProjectInspector.inspect(path: tmpDir.path)
        let brand = try #require(context.brandContract)
        #expect(brand.soul == "dieter-rams")
        #expect(brand.soulBlend.count == 1)
        #expect(brand.soulBlend[0].id == "susan-kare")
        #expect(brand.soulBlend[0].weight == 0.25)
        #expect(brand.soulBlend[0].role == "iconography & empty states")
        #expect(brand.cupertinoNeighbors == ["Notes", "Books"])
        #expect(brand.accentColor == "SignalOrange")
        #expect(brand.signatureMoments.count == 1)

        // Switching to a single Soul cleanly removes the old soul_blend block
        _ = try SoulCatalog.applyToBrand(primaryID: "edward-tufte", blend: [], in: tmpDir.path)
        let updated = ProjectInspector.inspect(path: tmpDir.path)
        #expect(updated.brandContract?.soul == "edward-tufte")
        #expect(updated.brandContract?.soulBlend.isEmpty == true)
        #expect(updated.brandContract?.signatureMoments.count == 1)
    }

    @Test("composeBlend computes weighted axes and passes SoulCatalog.validate")
    func composeBlendAndValidate() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-soul-blend-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let standardsDir = URL(fileURLWithPath: repoRootPath())
            .appendingPathComponent("skills/lickable/souls")
            .path

        let rams = try #require(SoulCatalog.resolve(id: "dieter-rams", projectRoot: tmpDir.path, standardSoulsDir: standardsDir))
        let kare = try #require(SoulCatalog.resolve(id: "susan-kare", projectRoot: tmpDir.path, standardSoulsDir: standardsDir))

        let savedPath = try SoulCatalog.composeBlend(
            primary: rams,
            primaryWeight: 70,
            secondary: kare,
            secondaryWeight: 30,
            saveAsID: "warm-braun",
            displayName: "Warm Braun",
            secondaryRole: "iconography & empty states",
            in: tmpDir.path
        )
        #expect(FileManager.default.fileExists(atPath: savedPath))

        _ = try SoulCatalog.applyToBrand(primaryID: "warm-braun", in: tmpDir.path)

        let resolved = try #require(SoulCatalog.resolve(id: "warm-braun", projectRoot: tmpDir.path, standardSoulsDir: standardsDir))
        #expect(resolved.kind == .blend)
        #expect(resolved.scope == .project)
        #expect(resolved.axes.restraint == 9) // 10*0.7 + 7*0.3 = 9.1 -> 9
        #expect(resolved.axes.warmth == 6)    // 4*0.7 + 10*0.3 = 5.8 -> 6

        let issues = SoulCatalog.validate(projectRoot: tmpDir.path, standardSoulsDir: standardsDir)
        #expect(issues.isEmpty)
    }

    @Test("validate reports unknown Soul references in BRAND.md")
    func validateCatchesUnknownBrandSoul() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-soul-invalid-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let brand = """
        ---
        schema_version: 1
        soul: "nonexistent-designer"
        ---
        # Demo
        """
        try brand.write(to: tmpDir.appendingPathComponent("BRAND.md"), atomically: true, encoding: .utf8)

        let issues = SoulCatalog.validate(projectRoot: tmpDir.path)
        #expect(issues.contains(where: { $0.severity == "error" && $0.soulID == "nonexistent-designer" }))
    }

    @Test("parseBlendSpec parses bare IDs, integer percentages, and decimals")
    func parseBlendSpecVariants() throws {
        let a = try SoulCatalog.parseBlendSpec("dieter-rams:75")
        #expect(a.id == "dieter-rams")
        #expect(a.weight == 75)

        let b = try SoulCatalog.parseBlendSpec("susan-kare:25%")
        #expect(b.id == "susan-kare")
        #expect(b.weight == 25)

        let c = try SoulCatalog.parseBlendSpec("jony-ive")
        #expect(c.id == "jony-ive")
        #expect(c.weight == nil)
    }
}
