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
        try "# Lickable".write(to: tmpSource.appendingPathComponent("skills/lickable/SKILL.md"), atomically: true, encoding: .utf8)
        try "# Rules".write(to: tmpSource.appendingPathComponent("rules/AGENTS.md"), atomically: true, encoding: .utf8)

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

        // Idempotent re-run (update)
        let rerun = try HarnessInstaller.install(
            sourceRoot: tmpSource.path,
            harnesses: detected,
            homeDirectory: tmpHome.path,
            mode: .copy,
            dryRun: false
        )
        #expect(rerun.actions.count == 5)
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
}
