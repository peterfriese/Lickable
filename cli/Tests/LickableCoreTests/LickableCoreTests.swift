import Foundation
import Testing
@testable import LickableCore

@Suite("LickableCore Tests")
struct LickableCoreTests {
    @Test("SemanticVersion parses and compares cleanly")
    func semanticVersionParsing() {
        let v17 = SemanticVersion(parsing: "17.0")
        let v18_2 = SemanticVersion(parsing: "\"18.2\"")
        let v26 = SemanticVersion(parsing: "26")
        let v27 = SemanticVersion(parsing: "iOS 27.0")

        #expect(v17 == SemanticVersion(major: 17, minor: 0))
        #expect(v18_2 == SemanticVersion(major: 18, minor: 2))
        #expect(v26 == SemanticVersion(major: 26, minor: 0))
        #expect(v27 == SemanticVersion(major: 27, minor: 0))
        #expect(v17! < v18_2!)
        #expect(v18_2! < v26!)
        #expect(v26! < v27!)
    }

    @Test("FrontmatterParser parses scalars, inline arrays, and object lists")
    func frontmatterParsing() throws {
        let md = """
        ---
        schema_version: 1
        app_name: "PulseNotes"
        min_ios_version: "26.0" # target liquid glass
        platforms: ["ios", "ipados"]
        targets_ipad: true
        targets_iphone_duo: false
        offline_posture: "offline-first"
        signature_moments:
          - id: "audio-waveform"
            name: "Live Voice Waveform"
            owner: "RecorderView.swift"
            rationale: "Core tactile recording canvas"
          - id: "quick-capture"
            name: "Quick Capture Sheet"
            owner: "CaptureView.swift"
            rationale: "Signature brand entry point"
        ---

        # PulseNotes
        """

        let parsed = try #require(FrontmatterParser.parse(markdown: md))
        #expect(parsed.scalars["app_name"] == "PulseNotes")
        #expect(parsed.scalars["min_ios_version"] == "26.0")
        #expect(parsed.bool(for: "targets_ipad") == true)
        #expect(parsed.bool(for: "targets_iphone_duo") == false)
        #expect(parsed.lists["platforms"] == ["ios", "ipados"])

        let moments = try #require(parsed.objectLists["signature_moments"])
        #expect(moments.count == 2)
        #expect(moments[0]["id"] == "audio-waveform")
        #expect(moments[1]["owner"] == "CaptureView.swift")
    }

    @Test("ProjectInspector reads pbxproj, PRODUCT.md, BRAND.md, and config precedence")
    func projectInspectorPrecedence() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-core-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let xcodeproj = tmpDir.appendingPathComponent("DemoApp.xcodeproj")
        try FileManager.default.createDirectory(at: xcodeproj, withIntermediateDirectories: true)
        let pbxproj = """
        buildSettings = {
            IPHONEOS_DEPLOYMENT_TARGET = 18.0;
            TARGETED_DEVICE_FAMILY = "1,2";
        };
        """
        try pbxproj.write(to: xcodeproj.appendingPathComponent("project.pbxproj"), atomically: true, encoding: .utf8)

        let productMD = """
        ---
        app_name: "DemoApp"
        min_ios_version: "26.0"
        targets_iphone_duo: true
        offline_posture: "offline-first"
        ---
        # DemoApp
        """
        try productMD.write(to: tmpDir.appendingPathComponent("PRODUCT.md"), atomically: true, encoding: .utf8)

        let brandMD = """
        ---
        cupertino_neighbors: ["Notes", "Reminders"]
        accent_color: "CoralAccent"
        typography_design: "rounded"
        signature_moments:
          - id: "hero-card"
            name: "Hero Summary"
            owner: "HomeView.swift"
            rationale: "Primary visual anchor"
        ---
        # Brand
        """
        try brandMD.write(to: tmpDir.appendingPathComponent("BRAND.md"), atomically: true, encoding: .utf8)

        let context = ProjectInspector.inspect(path: tmpDir.path)
        #expect(context.appName == "DemoApp")
        #expect(context.detectedFromBuildFiles == SemanticVersion(major: 18, minor: 0))
        #expect(context.minIOSVersion == SemanticVersion(major: 26, minor: 0))
        #expect(context.liquidGlassEnabled == true)
        #expect(context.targetsIPad == true)
        #expect(context.targetsIPhoneDuo == true)
        #expect(context.offlinePosture == .offlineFirst)
        #expect(context.brandContract?.signatureMoments.count == 1)
    }

    @Test("IgnoreStore round-trips entries and matches rule/file/line")
    func ignoreStoreRoundTrip() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-ignore-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let file = IgnoreFile(ignores: [
            IgnoreEntry(
                rule: "LK-S01",
                file: "Sources/HeroView.swift",
                line: 42,
                reason: "Intentional custom backdrop for Signature Moment",
                signatureMoment: "hero-canvas"
            )
        ])
        try IgnoreStore.save(file, to: tmpDir.path)

        let loaded = IgnoreStore.load(from: tmpDir.path)
        #expect(loaded.ignores.count == 1)
        #expect(loaded.isIgnored(ruleID: "LK-S01", relativeFile: "Sources/HeroView.swift", line: 42) == true)
        #expect(loaded.isIgnored(ruleID: "LK-S01", relativeFile: "Sources/HeroView.swift", line: 43) == false)
        #expect(loaded.isIgnored(ruleID: "LK-S02", relativeFile: "Sources/HeroView.swift", line: 42) == false)
    }

    @Test("EnvCache writes .lickable/env.json and appends .gitignore entry once")
    func envCacheAndGitignore() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-env-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let gitignore = tmpDir.appendingPathComponent(".gitignore")
        try ".DS_Store\n".write(to: gitignore, atomically: true, encoding: .utf8)

        let snap = EnvSnapshot(
            xcode: XcodeEnvInfo(version: "27.2", additionalDocsCount: 20),
            project: ProjectEnvInfo(from: ProjectContext(rootPath: tmpDir.path, appName: "Test")),
            adapters: AdapterRouting(buildAndRun: ["flowdeck", "xcode"]),
            tools: [:],
            cooperatingSkills: ["swiftui-specialist"],
            simulators: SimulatorsEnvInfo(compactIPhone: "iPhone 17 Pro")
        )
        try EnvCache.save(snap, to: tmpDir.path, ensureGitignore: true)
        try EnvCache.save(snap, to: tmpDir.path, ensureGitignore: true)

        #expect(FileManager.default.fileExists(atPath: EnvCache.fileURL(in: tmpDir.path).path))
        let gitignoreContents = try String(contentsOf: gitignore, encoding: .utf8)
        let occurrences = gitignoreContents.components(separatedBy: ".lickable/env.json").count - 1
        #expect(occurrences == 1)
    }

    @Test("HarnessInstaller detects and installs across Antigravity, Claude, Cursor, Codex, and OpenCode")
    func multiHarnessInstaller() throws {
        let tmpHome = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-home-\(UUID().uuidString)")
        let tmpSource = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-src-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpHome.appendingPathComponent(".gemini"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpHome.appendingPathComponent(".claude"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpHome.appendingPathComponent(".cursor"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpHome.appendingPathComponent(".codex"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpHome.appendingPathComponent(".config/opencode"), withIntermediateDirectories: true)

        try FileManager.default.createDirectory(at: tmpSource.appendingPathComponent("skills/lickable"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpSource.appendingPathComponent("rules"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpSource.appendingPathComponent("assets"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpSource.appendingPathComponent("showcase/demo"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: tmpSource.appendingPathComponent("evals/corpus"), withIntermediateDirectories: true)
        try "{\"name\":\"lickable\"}".write(to: tmpSource.appendingPathComponent("plugin.json"), atomically: true, encoding: .utf8)
        try "# Lickable".write(to: tmpSource.appendingPathComponent("skills/lickable/SKILL.md"), atomically: true, encoding: .utf8)
        try "# Rules".write(to: tmpSource.appendingPathComponent("rules/AGENTS.md"), atomically: true, encoding: .utf8)
        try "# Showcase".write(to: tmpSource.appendingPathComponent("showcase/demo/README.md"), atomically: true, encoding: .utf8)
        try "# Evals".write(to: tmpSource.appendingPathComponent("evals/corpus/README.md"), atomically: true, encoding: .utf8)

        defer {
            try? FileManager.default.removeItem(at: tmpHome)
            try? FileManager.default.removeItem(at: tmpSource)
        }

        let detected = HarnessInstaller.detectHarnesses(homeDirectory: tmpHome.path)
        #expect(Set(detected) == Set(AgentHarness.allCases))

        let dryReport = try HarnessInstaller.install(
            sourceRoot: tmpSource.path,
            harnesses: detected,
            homeDirectory: tmpHome.path,
            mode: .symlink,
            dryRun: true
        )
        #expect(dryReport.actions.allSatisfy { $0.status == "planned" })
        #expect(!FileManager.default.fileExists(atPath: "\(tmpHome.path)/.claude/skills/lickable"))

        let liveReport = try HarnessInstaller.install(
            sourceRoot: tmpSource.path,
            harnesses: detected,
            homeDirectory: tmpHome.path,
            mode: .symlink,
            dryRun: false
        )
        #expect(liveReport.actions.count == 5)
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.gemini/config/plugins/lickable/skills/lickable/SKILL.md"))
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.claude/skills/lickable/SKILL.md"))
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.cursor/skills/lickable/SKILL.md"))
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.cursor/rules/lickable.mdc"))
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.agents/skills/lickable/SKILL.md"))
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.config/opencode/skills/lickable/SKILL.md"))

        // Idempotent re-run (update) in copy mode excludes showcase/ and evals/
        let rerun = try HarnessInstaller.install(
            sourceRoot: tmpSource.path,
            harnesses: detected,
            homeDirectory: tmpHome.path,
            mode: .copy,
            dryRun: false
        )
        #expect(rerun.actions.count == 5)
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.gemini/config/plugins/lickable/plugin.json"))
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.gemini/config/plugins/lickable/skills/lickable/SKILL.md"))
        #expect(FileManager.default.fileExists(atPath: "\(tmpHome.path)/.gemini/config/plugins/lickable/rules/AGENTS.md"))
        #expect(!FileManager.default.fileExists(atPath: "\(tmpHome.path)/.gemini/config/plugins/lickable/showcase"))
        #expect(!FileManager.default.fileExists(atPath: "\(tmpHome.path)/.gemini/config/plugins/lickable/evals"))
    }

    @Test("ProjectInspector detects macOS, watchOS, and visionOS targets from pbxproj")
    func multiPlatformDetection() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-multiplat-\(UUID().uuidString)")
        let xcodeproj = tmpDir.appendingPathComponent("EcosystemApp.xcodeproj")
        try FileManager.default.createDirectory(at: xcodeproj, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let pbx = """
        buildSettings = {
            IPHONEOS_DEPLOYMENT_TARGET = 26.0;
            MACOSX_DEPLOYMENT_TARGET = 15.0;
            WATCHOS_DEPLOYMENT_TARGET = 11.0;
            XROS_DEPLOYMENT_TARGET = 2.0;
            TARGETED_DEVICE_FAMILY = "1,2";
        };
        """
        try pbx.write(to: xcodeproj.appendingPathComponent("project.pbxproj"), atomically: true, encoding: .utf8)

        let ctx = ProjectInspector.inspect(path: tmpDir.path)
        #expect(ctx.platforms == [.ios, .ipados, .macos, .watchos, .visionos])
    }

    @Test("ProjectInspector discovers monorepo xcodeproj and Package.swift up to depth 3 while skipping ignored directories")
    func monorepoBoundedDiscovery() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-monorepo-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        // Ignored directories should never win discovery
        let showcaseProj = tmpDir.appendingPathComponent("showcase/Demo.xcodeproj")
        try FileManager.default.createDirectory(at: showcaseProj, withIntermediateDirectories: true)
        try "buildSettings = { IPHONEOS_DEPLOYMENT_TARGET = 17.0; };"
            .write(to: showcaseProj.appendingPathComponent("project.pbxproj"), atomically: true, encoding: .utf8)

        let nodeProj = tmpDir.appendingPathComponent("node_modules/Dep.xcodeproj")
        try FileManager.default.createDirectory(at: nodeProj, withIntermediateDirectories: true)
        try "buildSettings = { IPHONEOS_DEPLOYMENT_TARGET = 16.0; };"
            .write(to: nodeProj.appendingPathComponent("project.pbxproj"), atomically: true, encoding: .utf8)

        // Real monorepo app lives at depth 2: apps/apple/Sofia.xcodeproj
        let nestedProj = tmpDir.appendingPathComponent("apps/apple/Sofia.xcodeproj")
        try FileManager.default.createDirectory(at: nestedProj, withIntermediateDirectories: true)
        let sofiaPbx = """
        buildSettings = {
            IPHONEOS_DEPLOYMENT_TARGET = 26.0;
            MACOSX_DEPLOYMENT_TARGET = 26.0;
            TARGETED_DEVICE_FAMILY = "1,2";
        };
        """
        try sofiaPbx.write(to: nestedProj.appendingPathComponent("project.pbxproj"), atomically: true, encoding: .utf8)

        let ctx = ProjectInspector.inspect(path: tmpDir.path)
        #expect(ctx.appName == "Sofia")
        #expect(ctx.minIOSVersion == SemanticVersion(major: 26, minor: 0))
        #expect(ctx.detectedFromBuildFiles == SemanticVersion(major: 26, minor: 0))
        #expect(ctx.liquidGlassEnabled == true)
        #expect(ctx.targetsIPad == true)
        #expect(ctx.platforms == [.ios, .ipados, .macos])

        // Verify depth 0 wins over depth 2 when present
        let rootProj = tmpDir.appendingPathComponent("RootApp.xcodeproj")
        try FileManager.default.createDirectory(at: rootProj, withIntermediateDirectories: true)
        try "buildSettings = { IPHONEOS_DEPLOYMENT_TARGET = 18.0; };"
            .write(to: rootProj.appendingPathComponent("project.pbxproj"), atomically: true, encoding: .utf8)

        let rootCtx = ProjectInspector.inspect(path: tmpDir.path)
        #expect(rootCtx.appName == "RootApp")
        #expect(rootCtx.minIOSVersion == SemanticVersion(major: 18, minor: 0))

        // Verify Package.swift fallback at depth 2 (ignoring showcase/Package.swift)
        let spmDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-monorepo-spm-\(UUID().uuidString)")
        let spmShowcase = spmDir.appendingPathComponent("showcase")
        let spmNested = spmDir.appendingPathComponent("packages/CoreKit")
        try FileManager.default.createDirectory(at: spmShowcase, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: spmNested, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: spmDir) }

        try "platforms: [.iOS(.v17)]"
            .write(to: spmShowcase.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)
        try "platforms: [.iOS(.v26), .macOS(.v15)]"
            .write(to: spmNested.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)

        let spmCtx = ProjectInspector.inspect(path: spmDir.path)
        #expect(spmCtx.minIOSVersion == SemanticVersion(major: 26, minor: 0))
        #expect(spmCtx.liquidGlassEnabled == true)
        #expect(spmCtx.platforms == [.ios, .macos])

        // Verify depth 4 is out of bounds
        let deepDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-monorepo-deep-\(UUID().uuidString)")
        let deepProj = deepDir.appendingPathComponent("a/b/c/d/TooDeep.xcodeproj")
        try FileManager.default.createDirectory(at: deepProj, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: deepDir) }
        try "buildSettings = { IPHONEOS_DEPLOYMENT_TARGET = 26.0; };"
            .write(to: deepProj.appendingPathComponent("project.pbxproj"), atomically: true, encoding: .utf8)

        let deepCtx = ProjectInspector.inspect(path: deepDir.path)
        #expect(deepCtx.detectedFromBuildFiles == nil)
        #expect(deepCtx.minIOSVersion == SemanticVersion(major: 18, minor: 0))

        // Verify depth 3 is discovered
        let depth3Proj = deepDir.appendingPathComponent("a/b/c/Depth3.xcodeproj")
        try FileManager.default.createDirectory(at: depth3Proj, withIntermediateDirectories: true)
        try "buildSettings = { IPHONEOS_DEPLOYMENT_TARGET = 26.0; };"
            .write(to: depth3Proj.appendingPathComponent("project.pbxproj"), atomically: true, encoding: .utf8)

        let depth3Ctx = ProjectInspector.inspect(path: deepDir.path)
        #expect(depth3Ctx.appName == "Depth3")
        #expect(depth3Ctx.minIOSVersion == SemanticVersion(major: 26, minor: 0))
    }
}
