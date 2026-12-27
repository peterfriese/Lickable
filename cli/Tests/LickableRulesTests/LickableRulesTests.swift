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

    @Test("Registry exposes all 39 modular rules across 5 Licks")
    func registryRuleCount() {
        #expect(LickRegistry.default.licks.count == 5)
        #expect(LickRegistry.default.allRules.count == 39)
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
}
