import Foundation
import Testing
@testable import LickableCore
@testable import LickableRules

@Suite("LickableRules AST Tests")
struct LickableRulesTests {
    private func project(
        minIOS: Int = 26,
        offlinePosture: OfflinePosture = .offlineFirst,
        duo: Bool = true
    ) -> ProjectContext {
        ProjectContext(
            rootPath: "/tmp/TestApp",
            appName: "TestApp",
            minIOSVersion: SemanticVersion(major: minIOS, minor: 0),
            targetsIPad: true,
            targetsIPhoneDuo: duo,
            offlinePosture: offlinePosture
        )
    }

    private func ruleIDs(
        in source: String,
        project: ProjectContext? = nil,
        includePreviews: Bool = false
    ) -> Set<String> {
        let engine = RuleEngine()
        let report = engine.scanSource(
            source,
            fileName: "Fixture.swift",
            project: project ?? self.project(),
            options: ScanOptions(includePreviews: includePreviews)
        )
        return Set(report.findings.map { $0.ruleID })
    }

    @Test("Registry exposes all 65 modular rules across 9 Licks")
    func registryRuleCount() {
        #expect(LickRegistry.default.licks.count == 9)
        #expect(LickRegistry.default.allRules.count == 63)
        #expect(LickRegistry.default.totalRuleCount == 65)
    }

    @Test("Deployment-target gating skips liquid-glass on iOS 18 and enables on iOS 26+")
    func deploymentTargetGating() {
        let source = """
        import SwiftUI
        struct GlassSample: View {
            var body: some View {
                List {
                    Text("Row").glassEffect()
                }
                .toolbar {
                    ToolbarItem { Image(systemName: "plus.circle.fill") }
                }
            }
        }
        struct OldAnim: Animatable {
            var animatableData: AnimatablePair<CGFloat, CGFloat>
        }
        """

        let ios18Findings = ruleIDs(in: source, project: project(minIOS: 18, duo: false))
        #expect(!ios18Findings.contains("LK-S07"))
        #expect(!ios18Findings.contains("LK-S10"))
        #expect(!ios18Findings.contains("LK-G01"))

        let ios26Findings = ruleIDs(in: source, project: project(minIOS: 26, duo: false))
        #expect(ios26Findings.contains("LK-S07"))
        #expect(ios26Findings.contains("LK-S10"))
        #expect(ios26Findings.contains("LK-G01"))
    }

    @Test("Context-aware LK-S07 allows checkmark.circle.fill in list rows even when List has a .toolbar modifier, but flags toolbar plus.circle.fill")
    func contextAwarePreEnclosedSymbol() {
        let canonical = """
        import SwiftUI
        struct RowView: View {
            var body: some View {
                List {
                    Label("Done", systemImage: "checkmark.circle.fill")
                }
                .toolbar {
                    ToolbarItem {
                        Button("Add", systemImage: "plus") {}
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: canonical).contains("LK-S07"))

        let badToolbar = """
        import SwiftUI
        struct ToolbarView: View {
            var body: some View {
                Text("Hi")
                    .toolbar {
                        ToolbarItem {
                            Button("Add", systemImage: "plus.circle") {}
                        }
                    }
            }
        }
        """
        #expect(ruleIDs(in: badToolbar).contains("LK-S07"))
    }

    @Test("Context-aware LK-S08 allows main-view safeAreaInset mini-player but flags sheet bottom save bar")
    func contextAwareSafeAreaInset() {
        let canonicalMiniPlayer = """
        import SwiftUI
        struct PlayerFeedView: View {
            var body: some View {
                List { Text("Track 1") }
                    .safeAreaInset(edge: .bottom) {
                        Text("Now Playing")
                    }
            }
        }
        """
        #expect(!ruleIDs(in: canonicalMiniPlayer).contains("LK-S08"))

        let badSheet = """
        import SwiftUI
        struct MainView: View {
            @State var show = false
            var body: some View {
                Text("Main")
                    .sheet(isPresented: $show) {
                        Form { Text("Name") }
                            .safeAreaInset(edge: .bottom) {
                                Button("Save") {}
                            }
                    }
            }
        }
        """
        #expect(ruleIDs(in: badSheet).contains("LK-S08"))
    }

    @Test("Multi-line ToolbarItemGroup(placement: .keyboard) triggers LK-S02")
    func multiLineKeyboardToolbar() {
        let source = """
        import SwiftUI
        struct FormView: View {
            var body: some View {
                TextField("Name", text: .constant(""))
                    .toolbar {
                        ToolbarItemGroup(
                            placement: .keyboard
                        ) {
                            Spacer()
                            Button("Done") {}
                        }
                    }
            }
        }
        """
        #expect(ruleIDs(in: source).contains("LK-S02"))
    }

    @Test("Hardcoded color rule LK-S12 scopes to View surface modifiers and skips utility parsers")
    func scopedHardcodedColor() {
        let utility = """
        import SwiftUI
        extension Color {
            static func brandTint() -> Color {
                Color(red: 0.2, green: 0.4, blue: 0.9)
            }
        }
        """
        #expect(!ruleIDs(in: utility).contains("LK-S12"))

        let viewWithHex = """
        import SwiftUI
        struct CardView: View {
            var body: some View {
                Text("Hello")
                    .background(Color(hex: "#F8F5F0"))
            }
        }
        """
        #expect(ruleIDs(in: viewWithHex).contains("LK-S12"))
    }

    @Test("Restraint LK-R01 skips dining Tip: $5.00 and LK-R02 gates on offline-first posture")
    func restraintContextRules() {
        let diningAndMedia = """
        import SwiftUI
        struct ReceiptView: View {
            var body: some View {
                List {
                    Text("Tip: $5.00")
                    Text("Offline Downloads")
                }
            }
        }
        """
        let clean = ruleIDs(in: diningAndMedia, project: project(offlinePosture: .offlineFirst))
        #expect(!clean.contains("LK-R01"))
        #expect(!clean.contains("LK-R02"))

        let offlineToolbar = """
        import SwiftUI
        struct FeedView: View {
            var body: some View {
                List {
                    Text("Tip: Swipe left to archive — Got it")
                }
                .toolbar {
                    ToolbarItem {
                        Label("Offline", systemImage: "wifi.slash")
                    }
                }
            }
        }
        """
        let onOfflineFirst = ruleIDs(in: offlineToolbar, project: project(offlinePosture: .offlineFirst))
        #expect(onOfflineFirst.contains("LK-R01"))
        #expect(onOfflineFirst.contains("LK-R02"))

        let onOnlineRequired = ruleIDs(in: offlineToolbar, project: project(offlinePosture: .onlineRequired))
        #expect(onOnlineRequired.contains("LK-R01"))
        #expect(!onOnlineRequired.contains("LK-R02"))
    }

    @Test("CoreIOS surface, control, sheet, adaptivity, typography, and perf rules trigger accurately")
    func coreIOSRuleCoverage() {
        let source = """
        import SwiftUI

        struct EditTaskSheet: View {
            @Environment(\\.horizontalSizeClass) var horizontalSizeClass
            @State private var name = ""
            @State private var showAlert = false
            @Namespace private var ns
            let items = ["A", "B"]

            var body: some View {
                ScrollView {
                    LazyVStack {
                        ForEach(items, id: \\.self) { item in
                            AnyView(Text(item))
                        }
                    }
                }
                List {
                    ForEach(Array(items.enumerated()), id: \\.offset) { _, item in
                        HStack {
                            Image(systemName: "star")
                            VStack {
                                Text(item)
                                Text("Subtitle")
                            }
                        }
                    }
                    Divider()
                }
                .scrollContentBackground(.hidden)
                .padding(.bottom, 34)
                .animation(.default)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3)) {
                    Text("Grid")
                }

                if horizontalSizeClass == .compact {
                    VStack { Text("One") }
                } else {
                    HStack { Text("One") }
                }

                Text(Date(), style: .timer)
                TextField("Task", text: $name)

                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                } label: {
                    Label("Sign in with Apple", systemImage: "apple.logo")
                }
                .buttonStyle(.plain)
                .font(.system(size: 14))

                Text("Small").font(.caption2)

                GeometryReader { geo in
                    Capsule()
                        .matchedGeometryEffect(id: "tab", in: ns)
                        .frame(width: min(geo.size.width, UIScreen.main.bounds.width))
                }
                .alert("Delete?", isPresented: $showAlert) {
                    Button("Delete Task") {}
                }
            }
        }
        """

        let detected = ruleIDs(in: source)
        let expectedCore: Set<String> = [
            "LK-S01", "LK-S03", "LK-S04", "LK-S05", "LK-S06", "LK-S09",
            "LK-S11", "LK-S13", "LK-S14", "LK-S15", "LK-S17", "LK-S18", "LK-S19",
            "LK-K01", "LK-K02", "LK-A01", "LK-A02", "LK-T01", "LK-T02",
            "LK-P01", "LK-P02", "LK-P03",
        ]
        #expect(expectedCore.isSubset(of: detected))
    }

    @Test("LiquidGlass LK-G02, LK-G03, LK-G04 trigger on stacked materials, missing container, and over-tinting")
    func liquidGlassRules() {
        let source = """
        import SwiftUI
        struct FloatingBar: View {
            var body: some View {
                HStack {
                    Button("Filter") {}
                        .background(.ultraThinMaterial)
                        .glassEffect()
                        .buttonStyle(.glassProminent)
                    Button("Sort") {}
                        .glassEffect(.regular.tint(.blue))
                }
            }
        }
        """
        let detected = ruleIDs(in: source, project: project(minIOS: 26))
        #expect(detected.contains("LK-G02"))
        #expect(detected.contains("LK-G03"))
        #expect(detected.contains("LK-G04"))
    }

    @Test("iPhoneDuo rules LK-D01 and LK-D02 activate only when Duo is targeted")
    func iPhoneDuoRules() {
        let source = """
        import SwiftUI
        struct ArticleDetailView: View {
            var body: some View {
                HStack {
                    List { Text("Sidebar") }
                    ScrollView { Text("Body") }
                }
            }
        }
        """
        let off = ruleIDs(in: source, project: project(duo: false))
        #expect(!off.contains("LK-D01"))
        #expect(!off.contains("LK-D02"))

        let on = ruleIDs(in: source, project: project(duo: true))
        #expect(on.contains("LK-D01"))
        #expect(on.contains("LK-D02"))
    }

    @Test("Accessibility rules LK-X01..X04 detect unlabelled icon buttons, sub-44pt frames, missing Reduce Motion, and unframed AsyncImage")
    func accessibilityRules() {
        let source = """
        import SwiftUI
        struct ActionCard: View {
            let show: Bool
            var body: some View {
                VStack {
                    AsyncImage(url: URL(string: "https://example.com/a.png"))
                    Button {
                    } label: {
                        Image(systemName: "trash")
                    }
                    .frame(width: 28, height: 28)

                    if show {
                        Text("Banner").transition(.move(edge: .top))
                    }
                }
            }
        }
        """
        let detected = ruleIDs(in: source)
        #expect(detected.contains("LK-X01"))
        #expect(detected.contains("LK-X02"))
        #expect(detected.contains("LK-X03"))
        #expect(detected.contains("LK-X04"))
    }

    @Test("#Preview blocks are skipped by default and inline + structured ignores suppress cleanly")
    func previewAndIgnoreHandling() {
        let source = """
        import SwiftUI
        struct DemoView: View {
            var body: some View {
                Text("Hi")
                    // lickable:ignore-next-line LK-S04
                    .font(.system(size: 16))
                    .background(Color(hex: "#FFFFFF")) // lickable:ignore LK-S12
            }
        }
        #Preview {
            Text("Preview")
                .font(.system(size: 12))
        }
        """

        #expect(ruleIDs(in: source, includePreviews: false).isEmpty)
        #expect(ruleIDs(in: source, includePreviews: true).contains("LK-S04"))

        // Structured .lickable/ignores.json suppression + matched index tracking
        let withIgnores = ProjectContext(
            rootPath: "/tmp/TestApp",
            appName: "TestApp",
            ignores: IgnoreFile(ignores: [
                IgnoreEntry(rule: "LK-S04", file: "Fixture.swift", line: 4, reason: "Intentional")
            ])
        )
        let unignoredSource = """
        import SwiftUI
        struct DemoView: View {
            var body: some View {
                Text("Hi").font(.system(size: 16))
            }
        }
        """
        let report = RuleEngine().scanSource(unignoredSource, fileName: "Fixture.swift", project: withIgnores)
        #expect(report.findings.isEmpty)
        #expect(report.suppressedCount == 1)
        #expect(report.matchedIgnoreIndices == [0])

        // Multi-line chained modifiers report the exact modifier line (line 5, not List's line 4)
        let multiline = """
        import SwiftUI
        struct SampleView: View {
            var body: some View {
                List { Text("Hello") }
                    .scrollContentBackground(.hidden)
            }
        }
        """
        let multiReport = RuleEngine().scanSource(multiline, fileName: "SampleView.swift", project: project())
        #expect(multiReport.findings.first?.ruleID == "LK-S01")
        #expect(multiReport.findings.first?.line == 5)
    }

    @Test("M2 microcopy, performance, accessibility, sheet, and custom font rules trigger accurately")
    func m2ExpandedRulesCoverage() {
        let source = """
        import SwiftUI

        struct LegacyCardRow: View {
            @ObservedObject var vm = FakeViewModel()
            @State var query = ""
            @State var showSheet = false
            @State var showAlert = false
            let items = ["B", "A"]

            var body: some View {
                let _ = DateFormatter()
                NavigationView {
                    TabView {
                        VStack {
                            ForEach(items.sorted(), id: \\.self) { item in
                                Text(item)
                                    .font(Font.custom("Georgia", size: 17))
                                    .textCase(.uppercase)
                                    .lineLimit(1)
                                    .onTapGesture { }
                                    .accessibilityLabel("Favorite button")
                            }
                            Text("1"); Text("2"); Text("3"); Text("4"); Image(systemName: "star")
                        }
                        .tabItem { Label("My Recent Activity Feed", systemImage: "clock") }
                    }
                }
                .searchable(text: $query)
                .onChange(of: query) { newValue in
                    _ = newValue
                }
                .sheet(isPresented: $showSheet) {
                    Form { Text("Edit") }
                }
                .alert("Proceed?", isPresented: $showAlert) {
                    Button("Yes") {}
                }
            }
        }
        """

        let detected = ruleIDs(in: source)
        let expectedM2: Set<String> = [
            "LK-M01", "LK-M02", "LK-M03", "LK-M04",
            "LK-P04", "LK-P05", "LK-P06", "LK-P07", "LK-P08",
            "LK-X05", "LK-X06", "LK-X07",
            "LK-K03", "LK-K04", "LK-T03",
        ]
        #expect(expectedM2.isSubset(of: detected))
    }

    @Test("AssetContrastEngine computes WCAG AA/AAA ratios and flags low-contrast & missing Dark variants")
    func assetCatalogContrastEngine() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("lickable-contrast-\(UUID().uuidString)")
        let goodSet = tmpDir.appendingPathComponent("Assets.xcassets/BrandBlue.colorset")
        let badSet = tmpDir.appendingPathComponent("Assets.xcassets/PastelYellow.colorset")
        try FileManager.default.createDirectory(at: goodSet, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: badSet, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let goodJSON = """
        {
          "colors" : [
            {
              "color" : {
                "color-space" : "srgb",
                "components" : { "alpha" : "1.000", "blue" : "0.750", "green" : "0.250", "red" : "0.000" }
              },
              "idiom" : "universal"
            },
            {
              "appearances" : [ { "appearance" : "luminosity", "value" : "dark" } ],
              "color" : {
                "color-space" : "srgb",
                "components" : { "alpha" : "1.000", "blue" : "1.000", "green" : "0.780", "red" : "0.450" }
              },
              "idiom" : "universal"
            }
          ]
        }
        """
        let badJSON = """
        {
          "colors" : [
            {
              "color" : {
                "color-space" : "srgb",
                "components" : { "alpha" : "1.000", "blue" : "0xAA", "green" : "0xEE", "red" : "0xFF" }
              },
              "idiom" : "universal"
            }
          ]
        }
        """
        try goodJSON.write(to: goodSet.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
        try badJSON.write(to: badSet.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)

        let report = AssetContrastEngine.audit(targetPath: tmpDir.path, minRatio: 4.5)
        #expect(report.colorSetsScanned == 2)
        #expect(report.missingDarkVariants == 1)
        #expect(report.failingChecks >= 2)

        let goodAudit = try #require(report.colorSets.first { $0.name == "BrandBlue" })
        #expect(goodAudit.hasDarkVariant == true)
        #expect(goodAudit.passesAll == true)

        let badAudit = try #require(report.colorSets.first { $0.name == "PastelYellow" })
        #expect(badAudit.hasDarkVariant == false)
        #expect(badAudit.passesAll == false)

        let findings = AssetContrastEngine.toFindings(from: report)
        #expect(findings.contains { $0.ruleID == "LK-C01" })
        #expect(findings.contains { $0.ruleID == "LK-C02" })
    }

    @Test("SARIFRenderer emits valid SARIF 2.1.0 JSON with rules and locations")
    func sarifOutputValidation() throws {
        let report = RuleEngine().scanSource(
            "import SwiftUI\nstruct V: View { var body: some View { List { Text(\"A\") }.scrollContentBackground(.hidden) } }\n",
            fileName: "Views/Sample.swift",
            project: project()
        )
        let sarifText = try SARIFRenderer.render(report: report)
        let data = try #require(sarifText.data(using: .utf8))
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["version"] as? String == "2.1.0")
        let runs = try #require(json["runs"] as? [[String: Any]])
        let results = try #require(runs.first?["results"] as? [[String: Any]])
        #expect(results.count == 1)
        #expect(results.first?["ruleId"] as? String == "LK-S01")
    }

    @Test("M4 platform Licks (macos, watchos, visionos) auto-gate by project platforms and detect all 9 platform rules")
    func m4PlatformLicks() {
        let macSource = """
        import SwiftUI
        struct MyMacApp: App {
            var body: some Scene {
                WindowGroup {
                    Text("Hello")
                        .navigationBarTitleDisplayMode(.inline)
                }
            }
        }
        """
        let iosOnly = ProjectContext(rootPath: "/tmp/App", appName: "App", platforms: [.ios])
        #expect(ruleIDs(in: macSource, project: iosOnly).isDisjoint(with: ["LK-MAC01", "LK-MAC02", "LK-MAC03"]))

        let macProj = ProjectContext(rootPath: "/tmp/App", appName: "App", platforms: [.ios, .macos])
        let macFindings = ruleIDs(in: macSource, project: macProj)
        #expect(Set(["LK-MAC01", "LK-MAC02", "LK-MAC03"]).isSubset(of: macFindings))

        let watchSource = """
        import SwiftUI
        struct WatchMetricView: View {
            var body: some View {
                HStack {
                    Text("A"); Text("B"); Text("C"); Text("D")
                }
                .font(.caption2)
                .background(.white)
            }
        }
        """
        let watchProj = ProjectContext(rootPath: "/tmp/App", appName: "App", platforms: [.watchos])
        let watchFindings = ruleIDs(in: watchSource, project: watchProj)
        #expect(Set(["LK-WCH01", "LK-WCH02", "LK-WCH03"]).isSubset(of: watchFindings))

        let visionSource = """
        import SwiftUI
        struct SpatialWindowView: View {
            var body: some View {
                Button("Open") {}
                    .buttonStyle(.plain)
                    .background(.black)
                    .safeAreaInset(edge: .bottom) { Text("Controls") }
            }
        }
        """
        let visionProj = ProjectContext(rootPath: "/tmp/App", appName: "App", platforms: [.visionos])
        let visionFindings = ruleIDs(in: visionSource, project: visionProj)
        #expect(Set(["LK-VIS01", "LK-VIS02", "LK-VIS03"]).isSubset(of: visionFindings))
    }

    @Test("LK-A01 resolves stored, computed, and local columns bindings while allowing adaptive columns")
    func fixedColumnGridResolvesBindings() {
        let fixedStored = """
        import SwiftUI
        struct FixedStoredGrid: View {
            private let columns = [GridItem(.fixed(160)), GridItem(.fixed(160))]
            var body: some View {
                LazyVGrid(columns: columns) {
                    Text("Card")
                }
            }
        }
        """
        #expect(ruleIDs(in: fixedStored).contains("LK-A01"))

        let fixedComputed = """
        import SwiftUI
        struct FixedComputedGrid: View {
            private var columns: [GridItem] {
                Array(repeating: GridItem(.flexible()), count: 3)
            }
            var body: some View {
                LazyVGrid(columns: self.columns) {
                    Text("Card")
                }
            }
        }
        """
        #expect(ruleIDs(in: fixedComputed).contains("LK-A01"))

        let fixedLocal = """
        import SwiftUI
        struct FixedLocalGrid: View {
            var body: some View {
                let cols: [GridItem] = [.init(.fixed(120)), .init(.fixed(120))]
                LazyVGrid(columns: cols) {
                    Text("Card")
                }
            }
        }
        """
        #expect(ruleIDs(in: fixedLocal).contains("LK-A01"))

        let adaptiveStored = """
        import SwiftUI
        struct AdaptiveStoredGrid: View {
            private let columns = [GridItem(.adaptive(minimum: 180), spacing: 16)]
            var body: some View {
                LazyVGrid(columns: columns) {
                    Text("Card")
                }
            }
        }
        """
        #expect(!ruleIDs(in: adaptiveStored).contains("LK-A01"))
    }

    @Test("LK-A02 resolves custom @Environment size-class and dynamic-type bindings, derived helpers, and switch branches while allowing AnyLayout and same-stack branches")
    func sizeClassStackSwapResolvesEnvironmentBindings() {
        let customEnvName = """
        import SwiftUI
        struct CompactSwitchView: View {
            @Environment(\\.horizontalSizeClass) private var sizeClass
            var body: some View {
                if sizeClass == .compact {
                    VStack { Text("Compact") }
                } else {
                    HStack { Text("Regular") }
                }
            }
        }
        """
        #expect(ruleIDs(in: customEnvName).contains("LK-A02"))

        let derivedHelper = """
        import SwiftUI
        struct DerivedHelperView: View {
            @Environment(\\.horizontalSizeClass) private var hClass
            private var isCompact: Bool { hClass == .compact }
            var body: some View {
                if isCompact {
                    VStack { Text("Compact") }
                } else {
                    HStack { Text("Regular") }
                }
            }
        }
        """
        #expect(ruleIDs(in: derivedHelper).contains("LK-A02"))

        let switchBranch = """
        import SwiftUI
        struct SwitchSizeClassView: View {
            @Environment(\\.horizontalSizeClass) private var sizeClass
            var body: some View {
                switch sizeClass {
                case .compact:
                    VStack { Text("Compact") }
                default:
                    HStack { Text("Regular") }
                }
            }
        }
        """
        #expect(ruleIDs(in: switchBranch).contains("LK-A02"))

        let dynamicTypeBinding = """
        import SwiftUI
        struct DynamicTypeSwapView: View {
            @Environment(\\.dynamicTypeSize) private var typeSize
            var body: some View {
                if typeSize >= .accessibility1 {
                    VStack { Text("Large") }
                } else {
                    HStack { Text("Standard") }
                }
            }
        }
        """
        #expect(ruleIDs(in: dynamicTypeBinding).contains("LK-A02"))

        let sameOuterStack = """
        import SwiftUI
        struct SameOuterStackView: View {
            @Environment(\\.horizontalSizeClass) private var sizeClass
            var body: some View {
                if sizeClass == .compact {
                    VStack {
                        HStack { Text("Row") }
                    }
                } else {
                    VStack {
                        Text("Expanded")
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: sameOuterStack).contains("LK-A02"))

        let anyLayoutAllowed = """
        import SwiftUI
        struct AnyLayoutView: View {
            @Environment(\\.horizontalSizeClass) private var sizeClass
            var body: some View {
                let layout = sizeClass == .compact ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                layout { Text("Safe") }
            }
        }
        """
        #expect(!ruleIDs(in: anyLayoutAllowed).contains("LK-A02"))
    }

    @Test("LK-D01 detects unconstrained prose ScrollViews regardless of struct name while exempting centered readable maxWidth, containerRelativeFrame, horizontal scrollers, and grids")
    func duoUnconstrainedProseRule() {
        let genericNamedProse = """
        import SwiftUI
        struct WorkspaceView: View {
            var body: some View {
                HStack {
                    VStack { Text("Sidebar") }.frame(width: 320)
                    ScrollView {
                        Text("Long editorial article prose that stretches wall-to-wall across an unfolded display without readable line length constraints.")
                            .font(.body)
                    }
                }
            }
        }
        """
        #expect(ruleIDs(in: genericNamedProse, project: project(duo: true)).contains("LK-D01"))
        #expect(!ruleIDs(in: genericNamedProse, project: project(duo: false)).contains("LK-D01"))

        let dynamicProseMember = """
        import SwiftUI
        struct ContentView: View {
            let article: Article
            var body: some View {
                ScrollView {
                    VStack(alignment: .leading) {
                        Text(article.body)
                            .font(.body)
                    }
                    .padding()
                }
            }
        }
        """
        #expect(ruleIDs(in: dynamicProseMember, project: project(duo: true)).contains("LK-D01"))

        let screenWidthConstraint = """
        import SwiftUI
        struct NotesView: View {
            var body: some View {
                ScrollView {
                    Text("Presenter rehearsal notes should stay crisp and readable even when unfolded across an iPhone Duo or wide iPad canvas.")
                        .frame(maxWidth: UIScreen.main.bounds.width)
                }
            }
        }
        """
        #expect(ruleIDs(in: screenWidthConstraint, project: project(duo: true)).contains("LK-D01"))

        let centeredReadableColumn = """
        import SwiftUI
        struct WorkspaceView: View {
            var body: some View {
                ScrollView {
                    VStack(alignment: .leading) {
                        Text("Long editorial article prose that stretches wall-to-wall across an unfolded display without readable line length constraints.")
                            .font(.body)
                    }
                    .frame(maxWidth: 680)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        """
        #expect(!ruleIDs(in: centeredReadableColumn, project: project(duo: true)).contains("LK-D01"))

        let containerRelativeProse = """
        import SwiftUI
        struct WorkspaceView: View {
            var body: some View {
                ScrollView {
                    Text("Long editorial article prose that stretches wall-to-wall across an unfolded display without readable line length constraints.")
                        .containerRelativeFrame(.horizontal) { width, _ in min(width, 680) }
                }
            }
        }
        """
        #expect(!ruleIDs(in: containerRelativeProse, project: project(duo: true)).contains("LK-D01"))

        let horizontalScroll = """
        import SwiftUI
        struct ArticleDetailView: View {
            var body: some View {
                ScrollView(.horizontal) {
                    HStack {
                        Text("Long editorial article prose that stretches across a horizontal carousel rather than a vertical reading column.")
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: horizontalScroll, project: project(duo: true)).contains("LK-D01"))

        let adaptiveGridOnly = """
        import SwiftUI
        struct GalleryView: View {
            private let columns = [GridItem(.adaptive(minimum: 180))]
            var body: some View {
                ScrollView {
                    Text("Studio")
                    LazyVGrid(columns: columns) {
                        Text("Long editorial article prose inside a multi-column adaptive grid tile rather than single-column wall-to-wall prose.")
                            .font(.body)
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: adaptiveGridOnly, project: project(duo: true)).contains("LK-D01"))

        let splitViewExempt = """
        import SwiftUI
        struct ArticleDetailView: View {
            var body: some View {
                NavigationSplitView {
                    List { Text("Chapters") }
                } detail: {
                    ScrollView {
                        Text("Long editorial article prose inside a canonical NavigationSplitView detail pane.")
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: splitViewExempt, project: project(duo: true)).contains("LK-D01"))
    }

    @Test("DuoRigidSplitRule LK-D02 detects fixed-width sidebar splits and scrollable columns while exempting adaptive layouts")
    func duoRigidSplitEdgeCases() {
        let fixedSidebarWithScroll = """
        import SwiftUI
        struct WorkspaceView: View {
            var body: some View {
                HStack {
                    VStack {
                        Text("Sidebar")
                    }
                    .frame(width: 320)

                    ScrollView {
                        Text("Body")
                    }
                }
            }
        }
        """
        #expect(ruleIDs(in: fixedSidebarWithScroll, project: project(duo: true)).contains("LK-D02"))
        #expect(!ruleIDs(in: fixedSidebarWithScroll, project: project(duo: false)).contains("LK-D02"))

        let constantMinWidthSidebarWithDivider = """
        import SwiftUI
        struct InspectorWorkspace: View {
            private let sidebarWidth: CGFloat = 260
            var body: some View {
                HStack(spacing: 0) {
                    SidebarPane()
                        .frame(minWidth: sidebarWidth, maxWidth: 340)
                    Divider()
                    DetailPane()
                }
            }
        }
        """
        #expect(ruleIDs(in: constantMinWidthSidebarWithDivider, project: project(duo: true)).contains("LK-D02"))

        let twoFixedColumnsOverflowingCompact = """
        import SwiftUI
        struct DualPanelView: View {
            var body: some View {
                HStack {
                    VStack { Text("Left") }.frame(width: 180)
                    VStack { Text("Right") }.frame(width: 180)
                }
            }
        }
        """
        #expect(ruleIDs(in: twoFixedColumnsOverflowingCompact, project: project(duo: true)).contains("LK-D02"))

        let viewThatFitsExempt = """
        import SwiftUI
        struct AdaptiveWorkspace: View {
            var body: some View {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        VStack { Text("Sidebar") }.frame(width: 320)
                        ScrollView { Text("Body") }
                    }
                    VStack {
                        Text("Sidebar")
                        ScrollView { Text("Body") }
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: viewThatFitsExempt, project: project(duo: true)).contains("LK-D02"))

        let regularOnlySidebarExempt = """
        import SwiftUI
        struct SizeClassSplitView: View {
            @Environment(\\.horizontalSizeClass) private var horizontalSizeClass
            var body: some View {
                HStack {
                    if horizontalSizeClass == .regular {
                        VStack { Text("Sidebar") }.frame(width: 300)
                    }
                    ScrollView { Text("Body") }
                }
            }
        }
        """
        #expect(!ruleIDs(in: regularOnlySidebarExempt, project: project(duo: true)).contains("LK-D02"))

        let outerRegularBranchExempt = """
        import SwiftUI
        struct AdaptiveBranchSplitView: View {
            @Environment(\\.horizontalSizeClass) private var horizontalSizeClass
            var body: some View {
                if horizontalSizeClass == .regular {
                    HStack {
                        List { Text("Sidebar") }
                        ScrollView { Text("Body") }
                    }
                } else {
                    NavigationStack {
                        List { Text("Sidebar") }
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: outerRegularBranchExempt, project: project(duo: true)).contains("LK-D02"))

        let horizontalCarouselExempt = """
        import SwiftUI
        struct CardStripView: View {
            var body: some View {
                ScrollView(.horizontal) {
                    HStack(spacing: 12) {
                        VStack { Text("Card 1") }.frame(width: 260)
                        VStack { Text("Card 2") }.frame(width: 260)
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: horizontalCarouselExempt, project: project(duo: true)).contains("LK-D02"))

        let flexibleMaxWidthExempt = """
        import SwiftUI
        struct FlexibleRowView: View {
            var body: some View {
                HStack {
                    VStack { Text("Left") }.frame(maxWidth: 320)
                    VStack { Text("Right") }.frame(maxWidth: .infinity)
                }
            }
        }
        """
        #expect(!ruleIDs(in: flexibleMaxWidthExempt, project: project(duo: true)).contains("LK-D02"))

        let thumbnailRowExempt = """
        import SwiftUI
        struct MediaRowView: View {
            var body: some View {
                HStack {
                    Image("cover")
                        .resizable()
                        .frame(width: 200, height: 120)
                    VStack {
                        Text("Title")
                        Text("Subtitle")
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: thumbnailRowExempt, project: project(duo: true)).contains("LK-D02"))
    }

    @Test("SheetFormWithoutNavStackRule (LK-K03) flags modal Form presentations and standalone sheet views while exempting NavigationStack and non-sheet views")
    func sheetFormWithoutNavStackCases() {
        let standaloneSheetStruct = """
        import SwiftUI
        struct EditNoteSheet: View {
            @State private var title = ""
            var body: some View {
                Form {
                    TextField("Title", text: $title)
                }
            }
        }
        """
        #expect(ruleIDs(in: standaloneSheetStruct).contains("LK-K03"))

        let presentationDetentsView = """
        import SwiftUI
        struct QuickAddView: View {
            @State private var title = ""
            var body: some View {
                Form {
                    TextField("Title", text: $title)
                }
                .presentationDetents([.medium, .large])
            }
        }
        """
        #expect(ruleIDs(in: presentationDetentsView).contains("LK-K03"))

        let sheetWithOnDismissAndContent = """
        import SwiftUI
        struct HostView: View {
            @State private var isPresented = false
            var body: some View {
                Button("Open") { isPresented = true }
                    .sheet(isPresented: $isPresented) {
                        print("dismissed")
                    } content: {
                        Form {
                            Text("Edit")
                        }
                    }
            }
        }
        """
        #expect(ruleIDs(in: sheetWithOnDismissAndContent).contains("LK-K03"))

        let fullScreenCoverWithSameFileView = """
        import SwiftUI
        struct HostView: View {
            @State private var isPresented = false
            var body: some View {
                Button("Open") { isPresented = true }
                    .fullScreenCover(isPresented: $isPresented) {
                        ComposerFormView()
                    }
            }
        }
        struct ComposerFormView: View {
            var body: some View {
                Form {
                    Text("Compose")
                }
            }
        }
        """
        #expect(ruleIDs(in: fullScreenCoverWithSameFileView).contains("LK-K03"))

        let nestedSheetDoesNotHideOuterForm = """
        import SwiftUI
        struct HostView: View {
            @State private var showOuter = false
            @State private var showInner = false
            var body: some View {
                Button("Open") { showOuter = true }
                    .sheet(isPresented: $showOuter) {
                        Form {
                            Button("More") { showInner = true }
                        }
                        .sheet(isPresented: $showInner) {
                            NavigationStack {
                                Text("Details")
                            }
                        }
                    }
            }
        }
        """
        #expect(ruleIDs(in: nestedSheetDoesNotHideOuterForm).contains("LK-K03"))

        let wrappedSheetStructExempt = """
        import SwiftUI
        struct EditNoteSheet: View {
            @State private var title = ""
            var body: some View {
                NavigationStack {
                    formContent
                        .navigationTitle("Edit Note")
                }
                .interactiveDismissDisabled(!title.isEmpty)
            }
            private var formContent: some View {
                Form {
                    TextField("Title", text: $title)
                }
            }
        }
        """
        #expect(!ruleIDs(in: wrappedSheetStructExempt).contains("LK-K03"))

        let callerWrappedSheetExempt = """
        import SwiftUI
        struct HostView: View {
            @State private var isPresented = false
            var body: some View {
                Button("Open") { isPresented = true }
                    .sheet(isPresented: $isPresented) {
                        NavigationStack {
                            EditNoteSheet()
                        }
                    }
            }
        }
        struct EditNoteSheet: View {
            var body: some View {
                Form {
                    Text("Edit")
                }
            }
        }
        """
        #expect(!ruleIDs(in: callerWrappedSheetExempt).contains("LK-K03"))

        let pushedSettingsFormWithChildSheetExempt = """
        import SwiftUI
        struct SettingsView: View {
            @State private var showSubSheet = false
            var body: some View {
                Form {
                    Button("Advanced") { showSubSheet = true }
                }
                .sheet(isPresented: $showSubSheet) {
                    NavigationStack {
                        Text("Advanced")
                    }
                    .presentationDetents([.medium])
                    .interactiveDismissDisabled(true)
                }
            }
        }
        """
        #expect(!ruleIDs(in: pushedSettingsFormWithChildSheetExempt).contains("LK-K03"))

        let nonModalSheetCompoundExempt = """
        import SwiftUI
        struct BalanceSheetView: View {
            var body: some View {
                Form {
                    Text("Assets")
                }
            }
        }
        struct SpreadsheetView: View {
            var body: some View {
                Form {
                    Text("Cells")
                }
            }
        }
        """
        #expect(!ruleIDs(in: nonModalSheetCompoundExempt).contains("LK-K03"))
    }

    @Test("LK-M01 detects vague OK/Confirm/Yes labels across confirmation dialogs, multi-button or question alerts, and label closures while exempting informational OK alerts and cancel roles")
    func vagueDialogCopyRuleCoverage() {
        let confirmationDialogOK = """
        import SwiftUI
        struct DeleteSheetView: View {
            @State private var showConfirm = false
            var body: some View {
                Button("Delete") { showConfirm = true }
                    .confirmationDialog("Are you sure?", isPresented: $showConfirm) {
                        Button("OK") {}
                        Button("Delete Entry", role: .destructive) {}
                    }
            }
        }
        """
        #expect(ruleIDs(in: confirmationDialogOK).contains("LK-M01"))

        let multiButtonAlertOK = """
        import SwiftUI
        struct ArchiveView: View {
            @State private var showAlert = false
            var body: some View {
                Text("Archive")
                    .alert("Archive Conversation", isPresented: $showAlert) {
                        Button("Cancel", role: .cancel) {}
                        Button("OK") {}
                    }
            }
        }
        """
        #expect(ruleIDs(in: multiButtonAlertOK).contains("LK-M01"))

        let questionAlertOK = """
        import SwiftUI
        struct DiscardView: View {
            @State private var showAlert = false
            var body: some View {
                Text("Draft")
                    .alert("Discard changes?", isPresented: $showAlert) {
                        Button("OK") {}
                    }
            }
        }
        """
        #expect(ruleIDs(in: questionAlertOK).contains("LK-M01"))

        let labelClosureAndConfirm = """
        import SwiftUI
        struct ConfirmActionView: View {
            @State private var showDialog = false
            var body: some View {
                Text("Transfer")
                    .confirmationDialog("Transfer Funds", isPresented: $showDialog) {
                        Button {
                        } label: {
                            Text("Confirm")
                        }
                    }
            }
        }
        """
        #expect(ruleIDs(in: labelClosureAndConfirm).contains("LK-M01"))

        let actionTrailingLabelClosure = """
        import SwiftUI
        struct SubmitActionView: View {
            @State private var showAlert = false
            var body: some View {
                Text("Form")
                    .alert("Send Invite", isPresented: $showAlert) {
                        Button(action: {}) {
                            Label("Yes", systemImage: "checkmark")
                        }
                    }
            }
        }
        """
        #expect(ruleIDs(in: actionTrailingLabelClosure).contains("LK-M01"))

        let informationalAlertOKExempt = """
        import SwiftUI
        struct ExportView: View {
            @State private var showDone = false
            var body: some View {
                Text("Report")
                    .alert("Export Complete", isPresented: $showDone) {
                        Button("OK") {}
                    } message: {
                        Text("Your report was saved to Files.")
                    }
            }
        }
        """
        #expect(!ruleIDs(in: informationalAlertOKExempt).contains("LK-M01"))

        let cancelRoleOKExempt = """
        import SwiftUI
        struct ErrorRetryView: View {
            @State private var showError = false
            var body: some View {
                Text("Sync")
                    .alert("Couldn't Sync", isPresented: $showError) {
                        Button("Retry") {}
                        Button("OK", role: .cancel) {}
                    }
            }
        }
        """
        #expect(!ruleIDs(in: cancelRoleOKExempt).contains("LK-M01"))

        let specificVerbButtonsExempt = """
        import SwiftUI
        struct CleanDialogView: View {
            @State private var showConfirm = false
            var body: some View {
                Button("OK") { showConfirm = true }
                    .confirmationDialog("Delete Draft?", isPresented: $showConfirm) {
                        Button("Delete Draft", role: .destructive) {}
                        Button("Keep Editing", role: .cancel) {}
                    }
            }
        }
        """
        #expect(!ruleIDs(in: specificVerbButtonsExempt).contains("LK-M01"))
    }

    @Test("LK-P08 detects print, URLSession, Task, sync I/O, persistence writes, and formatter/coder allocations inside View/ViewModifier bodies while exempting deferred action and lifecycle closures")
    func sideEffectInBodyRuleCoverage() {
        let printWithOnAppearChain = """
        import SwiftUI
        struct DebugBodyView: View {
            var body: some View {
                VStack {
                    let _ = print("rendering body")
                    Text("Hello")
                }
                .onAppear {
                    print("appeared cleanly")
                }
            }
        }
        """
        let printFindings = RuleEngine().scanSource(printWithOnAppearChain, fileName: "DebugBodyView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-P08" }
        #expect(printFindings.count == 1)

        let urlSessionInBody = """
        import SwiftUI
        struct NetworkBodyView: View {
            let url = URL(string: "https://example.com")!
            var body: some View {
                let _ = URLSession.shared.dataTask(with: url) { _, _, _ in }.resume()
                Text("Loading")
            }
        }
        """
        let urlFindings = RuleEngine().scanSource(urlSessionInBody, fileName: "NetworkBodyView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-P08" }
        #expect(urlFindings.count == 1)

        let bareURLSessionShared = """
        import SwiftUI
        struct SessionRefView: View {
            var body: some View {
                let session = URLSession.shared
                Text(String(describing: session))
            }
        }
        """
        #expect(ruleIDs(in: bareURLSessionShared).contains("LK-P08"))

        let unstructuredTaskAndSyncIO = """
        import SwiftUI
        struct HeavyBodyView: View {
            let fileURL = URL(fileURLWithPath: "/tmp/a.json")
            var body: some View {
                let _ = Task { }
                let _ = try? Data(contentsOf: fileURL)
                let _ = JSONDecoder()
                let _ = UserDefaults.standard.set(true, forKey: "seen")
                let _ = DispatchQueue.main.async { }
                Text("Done")
            }
        }
        """
        let heavyFindings = RuleEngine().scanSource(unstructuredTaskAndSyncIO, fileName: "HeavyBodyView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-P08" }
        #expect(heavyFindings.count == 5)

        let buttonLabelSideEffectFlagged = """
        import SwiftUI
        struct ButtonLabelView: View {
            var body: some View {
                Button {
                    print("tap action ok")
                } label: {
                    let _ = ISO8601DateFormatter()
                    Text("Tap")
                }
            }
        }
        """
        let buttonLabelFindings = RuleEngine().scanSource(buttonLabelSideEffectFlagged, fileName: "ButtonLabelView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-P08" }
        #expect(buttonLabelFindings.count == 1)

        let viewModifierBodyFlagged = """
        import SwiftUI
        struct LoggingModifier: ViewModifier {
            func body(content: Content) -> some View {
                let _ = debugPrint("modifier render")
                content
            }
        }
        """
        #expect(ruleIDs(in: viewModifierBodyFlagged).contains("LK-P08"))

        let cleanDeferredHandlersAndStaticCacheExempt = """
        import SwiftUI
        struct TaskModel { let title: String }
        struct Printer { func print(_ value: String) {} }
        struct CleanSideEffectsView: View {
            private static let formatter = DateFormatter()
            let url = URL(string: "https://example.com")!
            let bodyText = "Stored"
            @State private var query = ""
            let printer = Printer()

            var body: some View {
                func handleTap() {
                    print("local helper for button")
                }
                let _ = TaskModel(title: "Not a concurrency task")
                VStack {
                    Text(Date.now.formatted(.dateTime.hour().minute()))
                    Button("Save") {
                        print("button action")
                        Task {
                            _ = try? await URLSession.shared.data(from: url)
                        }
                        UserDefaults.standard.set(true, forKey: "saved")
                    }
                    Button(action: handleTap) {
                        Text("Helper")
                    }
                    CustomRow(onSelect: {
                        print("row selected")
                        Task.detached { }
                    })
                }
                .task {
                    let decoder = JSONDecoder()
                    _ = try? await URLSession.shared.data(from: url)
                    print(decoder)
                }
                .onAppear {
                    print("appeared")
                }
                .onChange(of: query) { _, newValue in
                    print(newValue)
                }
                .refreshable {
                    _ = try? await URLSession.shared.data(from: url)
                }
                .onTapGesture {
                    printer.print("tapped")
                }
                .sheet(isPresented: .constant(false), onDismiss: {
                    print("dismissed")
                }) {
                    Text("Sheet")
                }
            }
        }
        """
        #expect(!ruleIDs(in: cleanDeferredHandlersAndStaticCacheExempt).contains("LK-P08"))
    }

    @Test("InlineTipFooterRule LK-R01 detects inline tips across SwiftUI containers while exempting gratuity, TipKit, and dialogs")
    func inlineTipFooterRuleCoverage() {
        let scrollViewTip = """
        import SwiftUI
        struct ArticleView: View {
            var body: some View {
                ScrollView {
                    Text("Article content")
                    Text("Tip: Swipe left to archive — Got it")
                }
            }
        }
        """
        #expect(ruleIDs(in: scrollViewTip).contains("LK-R01"))

        let lazyVStackAndSafeAreaTips = """
        import SwiftUI
        struct FeedView: View {
            var body: some View {
                ScrollView {
                    LazyVStack {
                        Label("Quick tip: Double-tap to zoom", systemImage: "lightbulb")
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    Text("Pro tip: Hold any card to reorder")
                }
            }
        }
        """
        let multiFindings = RuleEngine().scanSource(lazyVStackAndSafeAreaTips, fileName: "FeedView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-R01" }
        #expect(multiFindings.count == 2)

        let splitTipBanner = """
        import SwiftUI
        struct SyncBannerView: View {
            @State private var showTip = true
            var body: some View {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Tip: Changes sync automatically with iCloud.")
                    }
                    Spacer()
                    Button {
                        showTip = false
                    } label: {
                        Text("Got it")
                    }
                }
            }
        }
        """
        #expect(ruleIDs(in: splitTipBanner).contains("LK-R01"))

        let sectionFooterDismissibleGestureTip = """
        import SwiftUI
        struct NotesListView: View {
            var body: some View {
                List {
                    Section {
                        Text("Note 1")
                    } footer: {
                        HStack {
                            Text("Swipe left to archive any note.")
                            Spacer()
                            Button("Got it") {}
                        }
                    }
                }
            }
        }
        """
        #expect(ruleIDs(in: sectionFooterDismissibleGestureTip).contains("LK-R01"))

        let cleanExemptions = """
        import SwiftUI
        import TipKit

        struct ReceiptAndTipKitView: View {
            struct ArchiveTip: Tip {
                var title: Text { Text("Tip: Swipe left to archive") }
                var message: Text? { Text("Pro tip: Hold to reorder") }
            }

            let formattedTip = "$4.50"
            @State private var showAlert = false

            var body: some View {
                List {
                    Text("Tip: $5.00")
                    Text("Tip: 18%")
                    Text("Tip: ¥500")
                    Text("Tip: 5.00")
                    Text("Tip: Included")
                    Text("Tip: \\(formattedTip)")
                    Text("Tip: Household budget")
                    TipView(ArchiveTip())
                }
                .alert("Notice", isPresented: $showAlert) {
                    Button("Got it") {}
                } message: {
                    Text("Tip: Swipe left to archive items.")
                }
            }
        }

        struct OnboardingSheetView: View {
            let dismiss: () -> Void
            var body: some View {
                VStack {
                    Text("Swipe left to organize your tasks.")
                    Button("Got it") { dismiss() }
                }
            }
        }
        """
        #expect(!ruleIDs(in: cleanExemptions).contains("LK-R01"))
    }

    @Test("CenteredMediaRowRule LK-T01 flags centered leading-media rows outside List/ForEach while exempting top-aligned, trailing-accessory, toolbar, and single-line rows")
    func centeredMediaRowRuleCoverage() {
        let standaloneAndContainerRows = """
        import SwiftUI

        struct StandaloneCardRow: View {
            var body: some View {
                HStack(alignment: .center) {
                    Image(systemName: "doc.text")
                        .resizable()
                        .frame(width: 48, height: 64)
                    VStack(alignment: .leading) {
                        Text("Long article headline that wraps across multiple lines")
                        Text("Subtitle summary")
                    }
                }
            }
        }

        struct AsyncScrollRow: View {
            let url = URL(string: "https://example.com/thumb.png")
            var body: some View {
                ScrollView {
                    LazyVStack {
                        HStack(spacing: 12) {
                            AsyncImage(url: url) { image in
                                image.resizable()
                            } placeholder: {
                                ProgressView()
                            }
                            .frame(width: 56, height: 56)

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Podcast Episode")
                                Label("38 min", systemImage: "clock")
                            }
                        }
                    }
                }
            }
        }

        struct ZStackArtworkRow: View {
            var body: some View {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8).fill(.blue.opacity(0.15))
                        Image(systemName: "waveform")
                    }
                    .frame(width: 44, height: 44)
                    VStack(alignment: .leading) {
                        Text("Audio Note")
                        HStack {
                            Text("Today")
                            Text("2:14")
                        }
                    }
                }
            }
        }
        """
        let findings = RuleEngine().scanSource(
            standaloneAndContainerRows,
            fileName: "MediaRows.swift",
            project: project()
        ).findings.filter { $0.ruleID == "LK-T01" }
        #expect(findings.count == 3)

        let cleanRows = """
        import SwiftUI

        struct CleanMediaRows: View {
            let isOnline: Bool
            var body: some View {
                VStack {
                    // Explicitly top-aligned media row wrapped in an outer centered HStack
                    HStack {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "doc.text")
                            VStack(alignment: .leading) {
                                Text("Headline")
                                Text("Subtitle")
                            }
                        }
                        Spacer()
                        Button("Open") {}
                    }

                    // Baseline-aligned media row
                    HStack(alignment: .firstTextBaseline) {
                        Image(systemName: "star")
                        VStack(alignment: .leading) {
                            Text("Headline")
                            Text("Subtitle")
                        }
                    }

                    // Disclosure row with trailing chevron (no leading media)
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Account Settings")
                            Text("Manage notifications and privacy")
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                    }

                    // Single-line mutually exclusive conditional inside VStack
                    HStack {
                        Image(systemName: "wifi")
                        VStack(alignment: .leading) {
                            if isOnline {
                                Text("Connected")
                            } else {
                                Text("Offline")
                            }
                        }
                    }

                    // Leading action Button (not artwork thumbnail)
                    HStack {
                        Button {
                        } label: {
                            Image(systemName: "play.fill")
                        }
                        VStack(alignment: .leading) {
                            Text("Track Name")
                            Text("Artist Name")
                        }
                    }

                    // Two side-by-side VStack columns
                    HStack {
                        VStack {
                            Image(systemName: "photo")
                            Text("Caption")
                        }
                        VStack {
                            Text("Title")
                            Text("Subtitle")
                        }
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        HStack {
                            Image(systemName: "folder")
                            VStack {
                                Text("Inbox")
                                Text("12 messages")
                            }
                        }
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: cleanRows).contains("LK-T01"))
    }

    @Test("MissingMonospacedDigitRule LK-T02 detects live timers, countdowns, formatted clocks, and numeric transitions while exempting monospaced digits and non-timer text")
    func missingMonospacedDigitRuleCoverage() {
        let flaggedTimersAndClocks = """
        import SwiftUI

        struct FlawedTimersView: View {
            @State private var elapsedSeconds = 142
            let start = Date()
            let end = Date().addingTimeInterval(300)
            let duration = Duration.seconds(95)
            let minutes = 2
            let seconds = 22
            let score = 42

            private var formattedStopwatch: String {
                String(format: "%02d:%02d", elapsedSeconds / 60, elapsedSeconds % 60)
            }

            var body: some View {
                VStack {
                    Text(timerInterval: start...end)
                    Text(start, style: .offset)
                    Text(duration, format: .time(pattern: .minuteSecond))
                    Text(duration.formatted(.time(pattern: .minuteSecond)))
                    Text("Timer: 02:22")
                        .font(.custom("Georgia", fixedSize: 16))
                    Text("04:18 remaining")
                        .font(.headline)
                    Text("30s left")
                    Text("01:23:45")
                    Text("00:45")
                    Text("02:14.5")
                    Text("-01:30")
                    Text("04:12")
                    Text(String(format: "%02d:%02d", minutes, seconds))
                    Text(formattedStopwatch)
                    Text("\\(minutes):\\(seconds)")
                    Text("\\(score)")
                        .contentTransition(.numericText())
                    Text(start, style: .timer)
                        .monospaced(false)
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        Text(context.date.formatted(.dateTime.hour().minute().second()))
                    }
                }
            }
        }

        struct OverriddenAncestorFontView: View {
            var body: some View {
                VStack {
                    Text("Timer: 01:05")
                        .font(.body)
                }
                .font(.headline.monospacedDigit())
            }
        }
        """
        let findings = RuleEngine().scanSource(
            flaggedTimersAndClocks,
            fileName: "FlawedTimersView.swift",
            project: project()
        ).findings.filter { $0.ruleID == "LK-T02" }
        #expect(findings.count == 19)

        let cleanTimersAndStaticText = """
        import SwiftUI

        struct TimerPreset {
            let title: String
        }

        struct CleanTimersAndCopyView: View {
            let start = Date()
            let end = Date().addingTimeInterval(120)
            let preset = TimerPreset(title: "Pasta")
            let host = "localhost"
            let port = 8080
            let tasksLeft = 3

            var body: some View {
                VStack {
                    // Direct monospaced satisfaction variants
                    Text(timerInterval: start...end)
                        .monospacedDigit()
                    Text(start, style: .timer)
                        .monospaced()
                    Text("Timer: 02:22")
                        .fontDesign(.monospaced)
                    Text("04:18 remaining")
                        .font(.headline.monospacedDigit())
                    Text("01:23:45")
                        .font(.system(.title2, design: .monospaced))
                    (Text("Timer: ") + Text(start, style: .timer))
                        .monospacedDigit()

                    // Inherited container monospaced modifier
                    VStack {
                        Text("Timer: 00:30")
                        Text("04:12")
                    }
                    .monospacedDigit()

                    HStack {
                        Text("00:45")
                    }
                    .font(.body.monospacedDigit())

                    // Static / non-timer copy that must never be flagged
                    Text("Timer")
                    Text("Start Countdown")
                    Text("Timer: \\(preset.title)")
                    Text("Tip: $5.00")
                    Text("3 tasks remaining")
                    Text("\\(tasksLeft) items left")
                    Text("5 min left in chapter")
                    Text("Swipe left to archive")
                    Text("9:41 AM")
                    Text("Timer starts at 9:30 AM")
                    Text("14:30")
                    Text("16:9")
                    Text("SLIDE 03")
                    Text("\\(host):\\(port)")
                    Text(Date.now.formatted(.dateTime.hour().minute()))

                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        VStack {
                            Text("Stopwatch")
                            Text(context.date.formatted(.dateTime.hour().minute().second()))
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: cleanTimersAndStaticText).contains("LK-T02"))
    }

    @Test("UnscaledCustomFontRule LK-T03 detects unscaled Font.custom(_:size:) and Font.custom(_:fixedSize:) while exempting relativeTo:, @ScaledMetric, UIFontMetrics, and non-Font custom calls")
    func unscaledCustomFontRuleCoverage() {
        let flaggedCustomFonts = """
        import SwiftUI

        extension Font {
            static let brandTitle = Font.custom("Georgia", fixedSize: 24)
            static let brandSubtitle = Self.custom("Georgia", size: 18)
            static let brandCaption = custom("Georgia", fixedSize: 12)
            static let brandBody: Self = .custom("Georgia", fixedSize: 16)
        }

        struct FlawedCustomFontsView: View {
            private let fixedPointSize: CGFloat = 16
            let isEmphasized = true
            let typedFont: Font = .custom("AvenirNext-Regular", fixedSize: 15)

            private var computedFont: Font {
                .custom("Georgia", size: 20)
            }

            private func helperFont() -> SwiftUI.Font {
                return .custom("Georgia", fixedSize: 19)
            }

            var body: some View {
                VStack {
                    Text("Fixed size")
                        .font(.custom("Georgia", fixedSize: 16))
                    Text("Chained modifier")
                        .font(.custom("Georgia", fixedSize: fixedPointSize).weight(.semibold))
                    Text("Missing relativeTo")
                        .font(.custom("Georgia", size: 17))
                    Text("Ternary font")
                        .font(isEmphasized ? .custom("Georgia", fixedSize: 18) : .body)
                    Text("Qualified Font")
                        .font(SwiftUI.Font.custom("Georgia", fixedSize: 14))
                }
                .environment(\\.font, .custom("Georgia", fixedSize: 16))
            }

            func makeAttributed() -> AttributedString {
                var text = AttributedString("Hello")
                text.font = .custom("Georgia", fixedSize: 15)
                return text
            }
        }
        """
        let findings = RuleEngine().scanSource(
            flaggedCustomFonts,
            fileName: "FlawedCustomFontsView.swift",
            project: project()
        ).findings.filter { $0.ruleID == "LK-T03" }
        #expect(findings.count == 14)

        let cleanCustomFonts = """
        import SwiftUI
        import UIKit

        struct CustomDetent {
            static func custom(_ name: String, size: CGFloat) -> CustomDetent { CustomDetent() }
            static func custom(_ name: String, fixedSize: CGFloat) -> CustomDetent { CustomDetent() }
        }

        struct CleanCustomFontsView: View {
            @ScaledMetric(relativeTo: .title) private var titleSize: CGFloat = 24
            @ScaledMetric private var bodySize: CGFloat = 17

            let detent: CustomDetent = .custom("sheet", fixedSize: 320)

            var body: some View {
                VStack {
                    Text("Relative to body")
                        .font(.custom("Georgia", size: 17, relativeTo: .body))
                    Text("Qualified relativeTo")
                        .font(Font.custom("Georgia", size: 22, relativeTo: .title2))
                    Text("ScaledMetric direct")
                        .font(.custom("Georgia", fixedSize: titleSize))
                    Text("ScaledMetric clamped")
                        .font(.custom("Georgia", fixedSize: min(self.bodySize, 34)))
                    Text("UIFontMetrics scaled")
                        .font(.custom("Georgia", fixedSize: UIFontMetrics.default.scaledValue(for: 16)))
                    Text("Semantic style")
                        .font(.headline)
                }
                .onAppear {
                    _ = CustomDetent.custom("card", size: 120)
                    _ = CustomDetent.custom("card", fixedSize: 120)
                }
            }
        }
        """
        #expect(!ruleIDs(in: cleanCustomFonts).contains("LK-T03"))
    }

    @Test("UnlabelledIconButtonRule LK-X01 detects action/intent trailing label closures in addition to label: closures while exempting labelled, text, and accessible buttons")
    func unlabelledIconButtonRuleCoverage() {
        let flaggedButtons = """
        import SwiftUI

        struct FlawedIconButtonsView: View {
            @State private var isFavorite = false

            var body: some View {
                VStack {
                    Button {
                        isFavorite.toggle()
                    } label: {
                        Image(systemName: "star")
                    }

                    Button(action: { isFavorite.toggle() }) {
                        Image(systemName: "star")
                    }
                    .buttonStyle(.plain)

                    Button(role: .destructive, action: deleteItem) {
                        Image(systemName: "trash")
                    }

                    Button(action: deleteItem, label: {
                        Image("custom-trash")
                    })

                    Button(intent: ToggleFavoriteIntent()) {
                        Image(systemName: isFavorite ? "star.fill" : "star")
                    }

                    SwiftUI.Button(role: .destructive, intent: DeleteIntent()) {
                        ZStack {
                            Circle()
                            Image(systemName: "xmark")
                        }
                    }

                    Button.init(action: deleteItem) {
                        Image(systemName: "minus")
                    }
                }
            }

            func deleteItem() {}
        }
        """
        let findings = RuleEngine().scanSource(
            flaggedButtons,
            fileName: "FlawedIconButtonsView.swift",
            project: project()
        ).findings.filter { $0.ruleID == "LK-X01" }
        #expect(findings.count == 7)

        let cleanButtons = """
        import SwiftUI

        enum CustomBuilder {
            static func Button(action: () -> Void, content: () -> Image) -> Image { content() }
        }

        struct CleanIconButtonsView: View {
            @State private var isFavorite = false

            var body: some View {
                VStack {
                    Button("Favorite", systemImage: "star") {
                        isFavorite.toggle()
                    }

                    Button("Save") {
                        _ = Image(systemName: "checkmark")
                    }

                    Button(action: { isFavorite.toggle() }) {
                        Label("Favorite", systemImage: "star")
                            .labelStyle(.iconOnly)
                    }

                    Button(action: { isFavorite.toggle() }) {
                        HStack {
                            Image(systemName: "star")
                            Text("Favorite")
                        }
                    }

                    Button(action: { isFavorite.toggle() }) {
                        Image("star-icon", label: Text("Favorite"))
                    }

                    Button(action: { isFavorite.toggle() }) {
                        Image(systemName: "star")
                            .accessibilityLabel("Favorite")
                    }

                    Button(action: { isFavorite.toggle() }) {
                        Image(systemName: "star")
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Favorite")

                    Button(action: { isFavorite.toggle() }) {
                        Image(systemName: "star")
                    }
                    .accessibilityHidden(true)

                    Button(action: { isFavorite.toggle() }) {
                        Image(systemName: "star")
                    }
                    .accessibilityRepresentation {
                        Button("Favorite") { isFavorite.toggle() }
                    }

                    Button(intent: ToggleFavoriteIntent()) {
                        Label("Favorite", systemImage: "star")
                    }

                    CustomBuilder.Button(action: {}) {
                        Image(systemName: "star")
                    }
                }
            }
        }
        """
        #expect(!ruleIDs(in: cleanButtons).contains("LK-X01"))
    }

    @Test("MissingReduceMotionFallbackRule LK-X03 detects spatial transitions and animated spatial transforms while exempting Reduce Motion checks, static layout tweaks, and non-spatial animations")
    func missingReduceMotionFallbackRuleCoverage() {
        let flaggedSources = [
            // Spatial transitions (.move, .slide, .scale, .offset, .push, asymmetric)
            """
            import SwiftUI
            struct PushBannerView: View {
                let visible: Bool
                var body: some View {
                    if visible {
                        Text("Saved").transition(.push(from: .trailing))
                    }
                }
            }
            """,
            """
            import SwiftUI
            struct OffsetTransitionView: View {
                let visible: Bool
                var body: some View {
                    if visible {
                        Text("Toast").transition(.asymmetric(insertion: .offset(y: 24), removal: .opacity))
                    }
                }
            }
            """,
            // Animated dynamic .offset via withAnimation
            """
            import SwiftUI
            struct SpringOffsetView: View {
                @State private var expanded = false
                var body: some View {
                    // TODO: check accessibilityReduceMotion later
                    Text("Card")
                        .onTapGesture {
                            withAnimation(.spring(duration: 0.4)) {
                                expanded.toggle()
                            }
                        }
                        .offset(y: expanded ? 12 : 0)
                }
            }
            """,
            // Animated dynamic .scaleEffect via .animation(_:value:)
            """
            import SwiftUI
            struct PressScaleView: View {
                @State private var isPressed = false
                var body: some View {
                    Circle()
                        .scaleEffect(isPressed ? 0.92 : 1.0, anchor: .center)
                        .animation(.snappy, value: isPressed)
                }
            }
            """,
            // Animated dynamic .rotationEffect and .rotation3DEffect
            """
            import SwiftUI
            struct ChevronRotateView: View {
                @State private var isOpen = false
                var body: some View {
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                        .onTapGesture {
                            withAnimation { isOpen.toggle() }
                        }
                }
            }
            """,
            """
            import SwiftUI
            struct FlipCardView: View {
                @State private var flipped = false
                var body: some View {
                    RoundedRectangle(cornerRadius: 12)
                        .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
                        .animation(.bouncy, value: flipped)
                }
            }
            """,
            // Animated .matchedGeometryEffect
            """
            import SwiftUI
            struct TabPillView: View {
                @Namespace private var ns
                @State private var selected = 0
                var body: some View {
                    Capsule()
                        .matchedGeometryEffect(id: "pill", in: ns)
                        .animation(.spring(), value: selected)
                }
            }
            """,
            // PhaseAnimator + dynamic offset
            """
            import SwiftUI
            struct PhaseBounceView: View {
                var body: some View {
                    PhaseAnimator([false, true]) { lifted in
                        Circle().offset(y: lifted ? -8 : 0)
                    }
                }
            }
            """,
            // ViewModifier with spatial transition
            """
            import SwiftUI
            struct SlideInModifier: ViewModifier {
                func body(content: Content) -> some View {
                    content.transition(.slide)
                }
            }
            """,
        ]

        for (index, source) in flaggedSources.enumerated() {
            #expect(
                ruleIDs(in: source).contains("LK-X03"),
                "Expected LK-X03 finding for flagged sample #\(index)"
            )
        }

        // Nested view without accessibilityReduceMotion inside an aware parent should still trigger
        let nestedSource = """
        import SwiftUI
        struct OuterAwareView: View {
            @Environment(\\.accessibilityReduceMotion) private var reduceMotion
            var body: some View {
                InnerUnawareView()
            }

            struct InnerUnawareView: View {
                @State private var expanded = false
                var body: some View {
                    Text("Nested")
                        .offset(y: expanded ? 10 : 0)
                        .animation(.spring, value: expanded)
                }
            }
        }
        """
        #expect(ruleIDs(in: nestedSource).contains("LK-X03"))

        let cleanSources = [
            // Reads @Environment(\.accessibilityReduceMotion)
            """
            import SwiftUI
            struct AwareMotionView: View {
                @Environment(\\.accessibilityReduceMotion) private var reduceMotion
                @State private var expanded = false
                var body: some View {
                    Text("Card")
                        .onTapGesture {
                            withAnimation(reduceMotion ? nil : .spring(duration: 0.4)) {
                                expanded.toggle()
                            }
                        }
                        .offset(y: expanded ? 12 : 0)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom))
                }
            }
            """,
            // Checks UIAccessibility.isReduceMotionEnabled
            """
            import SwiftUI
            struct UIKitAwareView: View {
                @State private var expanded = false
                var body: some View {
                    Text("Card")
                        .offset(y: expanded && !UIAccessibility.isReduceMotionEnabled ? 12 : 0)
                        .animation(.snappy, value: expanded)
                }
            }
            """,
            // Receives reduceMotion from parent
            """
            import SwiftUI
            struct ChildMotionView: View {
                let reduceMotion: Bool
                @State private var expanded = false
                var body: some View {
                    Text("Card")
                        .offset(y: expanded && !reduceMotion ? 12 : 0)
                        .animation(reduceMotion ? nil : .snappy, value: expanded)
                }
            }
            """,
            // Non-spatial opacity / identity transitions and non-spatial animations
            """
            import SwiftUI
            struct OpacityOnlyView: View {
                @State private var visible = false
                var body: some View {
                    VStack {
                        if visible {
                            Text("Status")
                                .transition(.opacity)
                        }
                        Button("Toggle") {
                            withAnimation(.snappy) {
                                visible.toggle()
                            }
                        }
                    }
                    .opacity(visible ? 1 : 0.6)
                }
            }
            """,
            // Static optical layout tweaks alongside non-spatial animation
            """
            import SwiftUI
            struct StaticOpticalTweakView: View {
                @State private var active = false
                var body: some View {
                    HStack {
                        Image(systemName: "star")
                            .offset(y: -1)
                            .scaleEffect(0.9, anchor: .center)
                            .rotationEffect(.degrees(-90))
                            .rotation3DEffect(.degrees(45), axis: (x: 0, y: 1, z: 0))
                        Text("Rating")
                            .opacity(active ? 1 : 0.5)
                    }
                    .animation(.snappy, value: active)
                }
            }
            """,
            // Dynamic offset with disabled animation (nil / .none) or no animation
            """
            import SwiftUI
            struct DisabledAnimationView: View {
                @State private var expanded = false
                var body: some View {
                    Text("Card")
                        .onTapGesture {
                            withAnimation(nil) {
                                expanded.toggle()
                            }
                        }
                        .offset(y: expanded ? 12 : 0)
                        .animation(nil, value: expanded)
                }
            }
            """,
            // Non-View helper struct
            """
            import SwiftUI
            struct PlainHelper {
                func offset(x: Double) -> Double { x }
                func run(flag: Bool) {
                    withAnimation(.spring) {
                        _ = self.offset(x: flag ? 10 : 0)
                    }
                }
            }
            """,
        ]

        for (index, source) in cleanSources.enumerated() {
            #expect(
                !ruleIDs(in: source).contains("LK-X03"),
                "Unexpected LK-X03 finding for clean sample #\(index)"
            )
        }
    }

    @Test("LK-VIS01 flags plain/borderless styles, bare buttons, and tap-gesture controls missing .hoverEffect() on visionOS")
    func visionOSMissingHoverEffectDetectsUnstyledInteractiveControls() {
        let visionProj = ProjectContext(rootPath: "/tmp/App", appName: "App", platforms: [.visionos])
        let iosOnlyProj = ProjectContext(rootPath: "/tmp/App", appName: "App", platforms: [.ios])

        let flaggedSources: [(String, Int)] = [
            // Bare Button inside VStack without .hoverEffect() or styled .buttonStyle
            (
                """
                import SwiftUI
                struct BareButtonView: View {
                    var body: some View {
                        VStack {
                            Button("Play") {}
                        }
                    }
                }
                """,
                1
            ),
            // Plain button style without .hoverEffect() (must not double-report)
            (
                """
                import SwiftUI
                struct PlainButtonView: View {
                    var body: some View {
                        Button("Open") {}
                            .buttonStyle(.plain)
                    }
                }
                """,
                1
            ),
            // Explicit PlainButtonStyle() / BorderlessButtonStyle()
            (
                """
                import SwiftUI
                struct ExplicitPlainStyleView: View {
                    var body: some View {
                        VStack {
                            Button("One") {}
                                .buttonStyle(PlainButtonStyle())
                            Button("Two") {}
                                .buttonStyle(.borderless)
                        }
                    }
                }
                """,
                2
            ),
            // Plain button with disabled hoverEffect
            (
                """
                import SwiftUI
                struct DisabledHoverView: View {
                    var body: some View {
                        Button("Open") {}
                            .buttonStyle(.plain)
                            .hoverEffect(.highlight, isEnabled: false)
                    }
                }
                """,
                1
            ),
            // Explicit .buttonStyle(.plain) inside List still strips hover
            (
                """
                import SwiftUI
                struct PlainInListView: View {
                    var body: some View {
                        List {
                            Button("Delete") {}
                                .buttonStyle(.plain)
                        }
                    }
                }
                """,
                1
            ),
            // Container-level .buttonStyle(.plain) without hoverEffect on buttons (no duplicates)
            (
                """
                import SwiftUI
                struct ContainerPlainView: View {
                    var body: some View {
                        VStack {
                            Button("Play") {}
                        }
                        .buttonStyle(.plain)
                    }
                }
                """,
                1
            ),
            // Custom interactive view with single-tap .onTapGesture missing .hoverEffect()
            (
                """
                import SwiftUI
                struct CustomTapCardView: View {
                    var body: some View {
                        VStack {
                            Text("Spatial Card")
                        }
                        .onTapGesture { }
                    }
                }
                """,
                1
            ),
            // visionOS-specific #if branch missing .hoverEffect()
            (
                """
                import SwiftUI
                struct VisionOnlyBranchView: View {
                    var body: some View {
                        #if os(visionOS)
                        Button("Launch") {}
                        #endif
                    }
                }
                """,
                1
            ),
        ]

        for (index, (source, expectedCount)) in flaggedSources.enumerated() {
            let findings = RuleEngine().scanSource(source, project: visionProj).findings.filter { $0.ruleID == "LK-VIS01" }
            #expect(
                findings.count == expectedCount,
                "Expected \(expectedCount) LK-VIS01 finding(s) for flagged sample #\(index), got \(findings.count)"
            )
            #expect(
                !ruleIDs(in: source, project: iosOnlyProj).contains("LK-VIS01"),
                "LK-VIS01 should not trigger on iOS-only projects for sample #\(index)"
            )
        }

        let cleanSources: [String] = [
            // Button with .hoverEffect()
            """
            import SwiftUI
            struct HoverButtonView: View {
                var body: some View {
                    VStack {
                        Button("Play") {}
                            .hoverEffect()
                    }
                }
            }
            """,
            // Plain button with .hoverEffect() on modifier chain
            """
            import SwiftUI
            struct PlainWithHoverView: View {
                var body: some View {
                    Button("Open") {}
                        .buttonStyle(.plain)
                        .hoverEffect(.lift)
                }
            }
            """,
            // Plain button with .hoverEffect() inside label closure
            """
            import SwiftUI
            struct PlainWithLabelHoverView: View {
                var body: some View {
                    Button {
                    } label: {
                        Label("Play", systemImage: "play")
                            .padding()
                            .hoverEffect()
                    }
                    .buttonStyle(.plain)
                }
            }
            """,
            // Styled system buttons (.bordered, .borderedProminent, .glass) and .glassEffect()
            """
            import SwiftUI
            struct StyledButtonsView: View {
                var body: some View {
                    HStack {
                        Button("Play") {}
                            .buttonStyle(.borderedProminent)
                        Button("Share") {}
                            .buttonStyle(.glass)
                        Button("Info") {}
                            .glassEffect()
                    }
                }
            }
            """,
            // Container-level styled .buttonStyle(.bordered)
            """
            import SwiftUI
            struct InheritedStyledButtonsView: View {
                var body: some View {
                    VStack {
                        Button("Play") {}
                        Button("Pause") {}
                    }
                    .buttonStyle(.bordered)
                }
            }
            """,
            // System interactive containers (List, Form, toolbar, ornament, Menu, alert)
            """
            import SwiftUI
            struct SystemChromeButtonsView: View {
                @State private var showAlert = false
                var body: some View {
                    NavigationStack {
                        List {
                            Button("Row Action") {}
                        }
                        .toolbar {
                            ToolbarItem(placement: .primaryAction) {
                                Button("Add") {}
                            }
                        }
                        .ornament(attachmentAnchor: .scene(.bottom)) {
                            HStack {
                                Button("Play") {}
                                Menu("More") {
                                    Button("Share") {}
                                }
                            }
                        }
                        .alert("Confirm", isPresented: $showAlert) {
                            Button("Delete", role: .destructive) {}
                        }
                    }
                }
            }
            """,
            // Custom tap gesture with .hoverEffect() and double-tap gesture
            """
            import SwiftUI
            struct CleanTapGesturesView: View {
                var body: some View {
                    VStack {
                        Text("Card")
                            .hoverEffect()
                            .onTapGesture { }
                        Image(systemName: "photo")
                            .onTapGesture(count: 2) { }
                    }
                }
            }
            """,
            // Excluded from visionOS via #if os(iOS) or #else of #if os(visionOS)
            """
            import SwiftUI
            struct PlatformGuardedButtonsView: View {
                var body: some View {
                    VStack {
                        #if os(iOS)
                        Button("iOS Only") {}
                            .buttonStyle(.plain)
                        #endif

                        #if os(visionOS)
                        Button("Spatial") {}
                            .hoverEffect()
                        #else
                        Button("Fallback") {}
                            .buttonStyle(.plain)
                        #endif
                    }
                }
            }
            """,
            // Non-View helper struct
            """
            import SwiftUI
            struct NonViewBuilderHelper {
                struct Button { init(_ title: String, _ action: () -> Void) {} }
                func make() {
                    _ = Button("Ignored") {}
                }
            }
            """,
        ]

        for (index, source) in cleanSources.enumerated() {
            #expect(
                !ruleIDs(in: source, project: visionProj).contains("LK-VIS01"),
                "Unexpected LK-VIS01 finding for clean sample #\(index)"
            )
        }
    }

    @Test("LK-X06 detects uncombined 4+ element row/card stacks and Card/Row structs while exempting grouped rows and structural screen stacks")
    func uncombinedComplexRowRuleCoverage() {
        let inlineUncombinedRow = """
        import SwiftUI
        struct ReportFeedView: View {
            var body: some View {
                VStack {
                    HStack {
                        Image(systemName: "doc")
                        Text("Quarterly Report")
                        Text("Updated today")
                        Text("42 pages")
                    }
                    .onTapGesture {}
                }
            }
        }
        """
        #expect(ruleIDs(in: inlineUncombinedRow).contains("LK-X06"))

        let cardStructFourElements = """
        import SwiftUI
        struct SummaryCard: View {
            var body: some View {
                HStack {
                    Image(systemName: "chart.bar")
                    VStack(alignment: .leading) {
                        Text("Revenue")
                        Text("$12,400")
                        Text("+8% MoM")
                    }
                }
            }
        }
        """
        #expect(ruleIDs(in: cardStructFourElements).contains("LK-X06"))

        let groupedInlineRow = """
        import SwiftUI
        struct CleanReportFeedView: View {
            var body: some View {
                VStack {
                    HStack {
                        Image(systemName: "doc")
                        Text("Quarterly Report")
                        Text("Updated today")
                        Text("42 pages")
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        """
        #expect(!ruleIDs(in: groupedInlineRow).contains("LK-X06"))

        let smallThreeElementRow = """
        import SwiftUI
        struct CompactRowView: View {
            var body: some View {
                HStack {
                    Image(systemName: "doc")
                    Text("Title")
                    Text("Subtitle")
                }
            }
        }
        """
        #expect(!ruleIDs(in: smallThreeElementRow).contains("LK-X06"))
    }

    @Test("LK-MAC02 ignores proxy wrapper calls and iOS-only Share Extension paths while flagging direct unguarded modifiers")
    func macOSIOSOnlyModifierProxyAndExtensionRefinements() {
        let macProj = ProjectContext(rootPath: "/tmp/Sofia", appName: "Sofia", platforms: [.ios, .macos])

        let proxySource = """
        import SwiftUI
        struct ReaderView: View {
            let content = Text("Hello")
            var body: some View {
                NavigationStack {
                    content.platform.statusBarHidden(true)
                    platform.navigationBarTitleDisplayMode(.inline)
                    Text("Body")
                        .compat.navigationBarBackButtonHidden(true)
                }
                .platform.navigationBarTitleDisplayMode(.inline)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.large)
                #endif
            }
        }
        """
        let proxyFindings = RuleEngine()
            .scanSource(proxySource, fileName: "Sofia/ReaderView.swift", project: macProj)
            .findings.filter { $0.ruleID == "LK-MAC02" }
        #expect(proxyFindings.isEmpty)

        let unguardedSource = """
        import SwiftUI
        struct AboutView: View {
            let view = Text("About")
            var body: some View {
                VStack {
                    view.navigationBarTitleDisplayMode(.inline)
                    Text("Footer").statusBarHidden(true)
                }
            }
        }
        """
        let unguardedFindings = RuleEngine()
            .scanSource(unguardedSource, fileName: "Sofia/AboutView.swift", project: macProj)
            .findings.filter { $0.ruleID == "LK-MAC02" }
        #expect(unguardedFindings.count == 2)

        for extPath in [
            "SofiaShare/Sources/ShareSheetView.swift",
            "apps/apple/SofiaShare/Sources/ShareSheetView.swift",
            "ShareExtension/ShareView.swift",
        ] {
            let extFindings = RuleEngine()
                .scanSource(unguardedSource, fileName: extPath, project: macProj)
                .findings.filter { $0.ruleID == "LK-MAC02" }
            #expect(extFindings.isEmpty, "Expected no LK-MAC02 findings for \(extPath)")
        }

        for nonExtPath in [
            "Packages/Share/Sources/ShareView.swift",
            "Shared/AboutView.swift",
        ] {
            let nonExtFindings = RuleEngine()
                .scanSource(unguardedSource, fileName: nonExtPath, project: macProj)
                .findings.filter { $0.ruleID == "LK-MAC02" }
            #expect(nonExtFindings.count == 2, "Expected LK-MAC02 findings for \(nonExtPath)")
        }
    }

    @Test("LK-S01 allows scrollContentBackground(.hidden) on TextEditor while flagging List and Form")
    func scrollContentBackgroundTextEditorExemption() {
        let cleanTextEditor = """
        import SwiftUI
        struct ItemInspectorView: View {
            @State private var notes = ""
            var body: some View {
                VStack {
                    TextEditor(text: $notes)
                        .textEditorStyle(.plain)
                        .scrollContentBackground(.hidden)
                        .padding(8)
                    TextEditor(text: $notes)
                        .scrollContentBackground(.hidden)
                }
            }
        }
        """
        let cleanFindings = RuleEngine()
            .scanSource(cleanTextEditor, fileName: "ItemInspectorView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-S01" }
        #expect(cleanFindings.isEmpty)

        let flaggedContainers = """
        import SwiftUI
        struct BadBackgroundsView: View {
            @State private var notes = ""
            var body: some View {
                VStack {
                    List { Text("Row") }
                        .scrollContentBackground(.hidden)
                    Form {
                        TextEditor(text: $notes)
                    }
                    .scrollContentBackground(.hidden)
                    TextEditor(text: $notes)
                        .background(
                            List { Text("Nested") }
                                .scrollContentBackground(.hidden)
                        )
                }
            }
        }
        """
        let flaggedFindings = RuleEngine()
            .scanSource(flaggedContainers, fileName: "BadBackgroundsView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-S01" }
        #expect(flaggedFindings.count == 3)
    }

    @Test("LK-P08 exempts Task and allocations inside control action closures while flagging body-evaluated work")
    func sideEffectInBodyActionClosureRefinements() {
        let cleanActionClosures = """
        import SwiftUI
        struct ArtifactCollectionView: View {
            let canUndo = true
            var body: some View {
                VStack {
                    UndoToast(message: "Archived") {
                        Task { await undoLastAction() }
                    }
                    UndoToast(message: "Deleted") {
                        let formatter = DateFormatter()
                        print(formatter.string(from: .now))
                        Task { await undoLastAction() }
                    }
                    UndoToast(message: "Moved") {
                        if canUndo {
                            Task { await undoLastAction() }
                        }
                    }
                }
            }
            func undoLastAction() async {}
        }
        """
        let cleanFindings = RuleEngine()
            .scanSource(cleanActionClosures, fileName: "ArtifactCollectionView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-P08" }
        #expect(cleanFindings.isEmpty)

        let customButtonLabelFlagged = """
        import SwiftUI
        struct CustomButtonView: View {
            var body: some View {
                CustomButton {
                    Task { await save() }
                } label: {
                    let _ = DateFormatter()
                    Text("Save")
                }
            }
            func save() async {}
        }
        """
        let customButtonFindings = RuleEngine()
            .scanSource(customButtonLabelFlagged, fileName: "CustomButtonView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-P08" }
        #expect(customButtonFindings.count == 1)

        let stillFlaggedBodyWork = """
        import SwiftUI
        struct BadBodyWorkView: View {
            let items = [1, 2, 3]
            var body: some View {
                CustomCard {
                    let _ = JSONDecoder()
                    Text("Hi")
                }
                VStack {
                    Task { await load() }
                }
                let _ = Task { }
                let _ = items.map { _ in Task { } }
            }
            func load() async {}
        }
        """
        let badFindings = RuleEngine()
            .scanSource(stillFlaggedBodyWork, fileName: "BadBodyWorkView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-P08" }
        #expect(badFindings.count == 4)
    }

    @Test("LK-S06 accepts contentShape inside Button label closure outside List")
    func plainButtonStyleLabelContentShape() {
        let cleanButtons = """
        import SwiftUI
        struct SettingsRowsView: View {
            var body: some View {
                VStack {
                    Button {
                        selectTheme()
                    } label: {
                        HStack {
                            Text("System")
                            Spacer()
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button(action: selectTheme) {
                        Text("Compact")
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button(action: selectTheme, label: {
                        Text("Labeled")
                            .contentShape(.rect)
                    })
                    .buttonStyle(.plain)
                }
            }
            func selectTheme() {}
        }
        """
        let cleanFindings = RuleEngine()
            .scanSource(cleanButtons, fileName: "SettingsRowsView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-S06" }
        #expect(cleanFindings.isEmpty)

        let flaggedButtons = """
        import SwiftUI
        struct FlaggedButtonsView: View {
            var body: some View {
                VStack {
                    Button {
                        selectTheme()
                    } label: {
                        HStack {
                            Text("Missing Shape")
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)

                    List {
                        Button {
                            selectTheme()
                        } label: {
                            Text("Inside List")
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    VStack {
                        Button {
                            selectTheme()
                        } label: {
                            Text("Inner")
                                .contentShape(Rectangle())
                        }
                        Text("Outer")
                    }
                    .buttonStyle(.plain)
                }
            }
            func selectTheme() {}
        }
        """
        let flaggedFindings = RuleEngine()
            .scanSource(flaggedButtons, fileName: "FlaggedButtonsView.swift", project: project())
            .findings.filter { $0.ruleID == "LK-S06" }
        #expect(flaggedFindings.count == 3)
    }
}
