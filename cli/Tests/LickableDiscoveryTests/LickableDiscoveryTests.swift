import Foundation
import Testing
@testable import LickableCore
@testable import LickableDiscovery

private struct MockProcessRunner: ProcessRunning {
    let whichMap: [String: String]
    let commandMap: [String: CommandOutput]

    func which(_ command: String) async -> String? {
        whichMap[command]
    }

    func run(executable: String, arguments: [String]) async -> CommandOutput {
        let key = ([executable] + arguments).joined(separator: " ")
        return commandMap[key] ?? CommandOutput(exitCode: 1, stderr: "not mocked: \(key)")
    }
}

private struct MockFileSystem: FileSystemProbing {
    let files: [String: String]
    let dirs: [String: [String]]

    func fileExists(atPath path: String) -> Bool {
        files[path] != nil || dirs[path] != nil
    }

    func readFile(atPath path: String) -> String? {
        files[path]
    }

    func listDirectory(atPath path: String) -> [String] {
        dirs[path] ?? []
    }
}

@Suite("LickableDiscovery Tests")
struct LickableDiscoveryTests {
    @Test("XcodeProbe and XcodeDocsProbe detect active Xcode and AdditionalDocumentation")
    func xcodeAndDocsProbes() async {
        let docsDir = "/Applications/Xcode.app/Contents/PlugIns/IDEIntelligenceChat.framework/Versions/A/Resources/AdditionalDocumentation"
        let runner = MockProcessRunner(
            whichMap: [:],
            commandMap: [
                "/usr/bin/xcode-select -p": CommandOutput(exitCode: 0, stdout: "/Applications/Xcode.app/Contents/Developer\n"),
                "/usr/bin/xcodebuild -version": CommandOutput(exitCode: 0, stdout: "Xcode 27.2\nBuild version 27B52\n"),
            ]
        )
        let fs = MockFileSystem(
            files: [:],
            dirs: [
                docsDir: [
                    "SwiftUI-Implementing-Liquid-Glass-Design.md",
                    "SwiftUI-New-Toolbar-Features.md",
                ]
            ]
        )
        let ctx = DiscoveryContext(
            projectRoot: "/tmp/App",
            homeDirectory: "/Users/tester",
            environment: [:],
            processRunner: runner,
            fileSystem: fs
        )

        let xcodeRes = await XcodeProbe().probe(in: ctx)
        #expect(xcodeRes.available == true)
        #expect(xcodeRes.version == "27.2")
        #expect(xcodeRes.metadata["build"] == "27B52")

        let docsRes = await XcodeDocsProbe().probe(in: ctx)
        #expect(docsRes.available == true)
        #expect(docsRes.path == docsDir)
        #expect(docsRes.subItems.count == 2)
    }

    @Test("SimctlProbe parses iPhone, iPad, and optional iPhone Duo devices")
    func simctlProbe() async {
        let simJSON = """
        {
          "runtimes": [
            { "name": "iOS 26.2", "isAvailable": true },
            { "name": "watchOS 26.2", "isAvailable": true }
          ],
          "devices": {
            "com.apple.CoreSimulator.SimRuntime.iOS-26-2": [
              { "name": "iPhone 17 Pro", "isAvailable": true },
              { "name": "iPad Pro 13-inch (M5)", "isAvailable": true },
              { "name": "iPhone Duo", "isAvailable": true }
            ]
          }
        }
        """
        let runner = MockProcessRunner(
            whichMap: [:],
            commandMap: [
                "/usr/bin/xcrun simctl list devices runtimes --json": CommandOutput(exitCode: 0, stdout: simJSON)
            ]
        )
        let ctx = DiscoveryContext(
            projectRoot: "/tmp/App",
            homeDirectory: "/Users/tester",
            environment: [:],
            processRunner: runner,
            fileSystem: MockFileSystem(files: [:], dirs: [:])
        )

        let result = await SimctlProbe().probe(in: ctx)
        #expect(result.available == true)
        #expect(result.metadata["compactIPhone"] == "iPhone 17 Pro")
        #expect(result.metadata["iPad"] == "iPad Pro 13-inch (M5)")
        #expect(result.metadata["iPhoneDuo"] == "iPhone Duo")
        #expect(result.subItems == ["iOS 26.2"])
    }

    @Test("DiscoveryRegistry computes capability-ordered adapters and loads declarative custom probes")
    func registryAndCustomProbes() async {
        let customProbesJSON = """
        {
          "probes": [
            {
              "id": "axe",
              "displayName": "AXe CLI",
              "command": "axe",
              "versionArgs": ["--version"],
              "capabilities": ["accessibilityTree"],
              "priority": 95
            }
          ]
        }
        """

        let runner = MockProcessRunner(
            whichMap: [
                "flowdeck": "/usr/local/bin/flowdeck",
                "axe": "/usr/local/bin/axe",
                "swiftlint": "/opt/homebrew/bin/swiftlint",
            ],
            commandMap: [
                "/usr/local/bin/flowdeck --version": CommandOutput(exitCode: 0, stdout: "2.1.0\n"),
                "/usr/local/bin/axe --version": CommandOutput(exitCode: 0, stdout: "0.4.0\n"),
                "/usr/bin/xcode-select -p": CommandOutput(exitCode: 0, stdout: "/Applications/Xcode.app/Contents/Developer\n"),
                "/usr/bin/xcodebuild -version": CommandOutput(exitCode: 0, stdout: "Xcode 27.2\n"),
            ]
        )

        let mcpConfig = """
        {
          "mcpServers": {
            "phonerig": { "command": "phonerig-mcp" },
            "sosumi": { "url": "https://sosumi.ai/mcp" }
          }
        }
        """

        let fs = MockFileSystem(
            files: [
                "/Users/tester/.gemini/antigravity/mcp_config.json": mcpConfig,
                "/tmp/App/.lickable/probes.json": customProbesJSON,
                "/Users/tester/.agents/skills/swiftui-specialist/SKILL.md": "---\nname: swiftui-specialist\n---",
            ],
            dirs: [
                "/Users/tester/.agents/skills": ["swiftui-specialist"],
                "/Applications/Xcode.app/Contents/PlugIns/IDEIntelligenceChat.framework/Versions/A/Resources/AdditionalDocumentation": [
                    "SwiftUI-Implementing-Liquid-Glass-Design.md"
                ],
            ]
        )

        let ctx = DiscoveryContext(
            projectRoot: "/tmp/App",
            homeDirectory: "/Users/tester",
            environment: [:],
            processRunner: runner,
            fileSystem: fs
        )

        let report = await DiscoveryRegistry.default.runAll(
            in: ctx,
            projectContext: ProjectContext(rootPath: "/tmp/App", appName: "App")
        )

        #expect(report.snapshot.adapters.buildAndRun == ["flowdeck", "xcode"])
        // Custom probe 'axe' (95) > phonerig (90) > flowdeck (80)
        #expect(report.snapshot.adapters.accessibilityTree == ["axe", "phonerig", "flowdeck"])
        #expect(report.snapshot.adapters.appleDocs.first == "xcode-docs")
        #expect(report.snapshot.adapters.appleDocs.contains("sosumi"))
        #expect(report.snapshot.adapters.appleDocs.last == "apple-md-endpoints")
        #expect(report.snapshot.cooperatingSkills == ["swiftui-specialist"])
        #expect(report.snapshot.adapters.linting == ["swift-linters"])
    }
}
