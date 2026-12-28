# Lickable Feature Roadmap

> **Vision:** Make Lickable the definitive Apple-native design, audit, and craft toolkit for SwiftUI apps — matching the breadth and determinism of [Impeccable](https://impeccable.style) while staying 100% grounded in Apple's Human Interface Guidelines, Swift's native toolchain, and live Simulator verification.

---

## Architectural Decisions Locked In

1. **Deployment-Target Aware Floor:** Base native craft rules apply from **iOS 17/18+** upward. iOS 26/27 **Liquid Glass** rules auto-enable when the project targets iOS 26+, and **iPhone Duo** checks run only when opted-in via `PRODUCT.md` or when a Duo target/runtime is present.
2. **Full Impeccable-Scale Vocabulary with Progressive Disclosure:** Expand from 9 to **~20 focused craft commands** organized by lifecycle (`Setup`, `Plan`, `Review`, `Refine`, `Verify`) so every intent has a crisp verb without bloating agent context.
3. **Authoritative Apple Resource Routing:** Never hardcode stale Apple API trivia. Discover and tap directly into:
   - Local **Xcode `AdditionalDocumentation/*.md`** and installed **Xcode/Apple Agent Skills**
   - Apple's direct **`.md` documentation & HIG endpoints**
   - Optional **Sosumi** (`sosumi` CLI / MCP / `sosumi.ai`) for search, WWDC transcripts, and external Swift-DocC.
4. **Swift-Native Monorepo CLI (`cli/`):** Replace bash/awk regex scanning with a `SwiftPM` CLI (`swift-syntax` + `CoreGraphics` + `Foundation`) living in `cli/` alongside `skills/`, `rules/`, and `plugin.json`. Ship prebuilt signed universal macOS binaries (Homebrew + GitHub Releases) with a self-bootstrapping shim in `skills/lickable/scripts/` and a minimal offline fallback.
5. **Modular Tool Discovery & Rule Engine ("Licks"):** Both tool discovery and static/asset rules are strictly modular from Day 1 — one `ToolProbe` per tool/source (run concurrently via a `DiscoveryRegistry`, plus declarative custom probes) and one `LickableRule` per rule organized into composable rule packs called **Licks** (`core-ios`, `liquid-glass`, `iphone-duo`, `accessibility`, `restraint`, `asset-contrast`, and v1.0 platform Licks) over a single-pass `swift-syntax` AST engine.
6. **Hybrid Per-Machine Tool Discovery:** `lickable doctor --json` runs all registered probes (CLIs, `Xcode.app` docs/skills, Simulators, read-only harness MCP configs). During `lickable init`, the agent merges live runtime-visible MCP servers (`phonerig`, `sosumi`, Xcode MCP) into a gitignored `.lickable/env.json`.
7. **Clean Team vs. Machine Separation:** Commit `PRODUCT.md`, `BRAND.md` (with structured YAML frontmatter for targets, tokens, and Signature Moments), and optional `.lickable/config.json` / `.lickable/ignores.json` to git; keep machine-local tool inventory in `.lickable/env.json`.

---

## 1. Removals, Generalizations & Fixes (What Doesn't Fit Native iOS Today)

An audit of `v0.1.0` identified rules, assumptions, and prose that are either over-fitted to a single seed app (PageOne), context-blind due to line-based regex scanning, or non-native baggage. These are scheduled for cleanup in **M1 (`v0.2.0`)**:

| Area | Current Behavior (`v0.1.0`) | Problem for General Native iOS Apps | Target Fix (`v0.2.0`) |
| :--- | :--- | :--- | :--- |
| **Linux GNU bash/awk scanner** | `skills/lickable/scripts/swiftui-audit-scan.sh` optimizes for Linux GNU userlands with `awk` regexes | Native iOS development happens on macOS with Xcode; line-by-line regex misses multi-line SwiftUI modifiers, `#Preview` blocks, and block comments | Replace with Swift CLI (`swift-syntax` AST engine) + self-bootstrapping shim |
| **Hardcoded `"Tip:"` / `"Offline"` grep (`LK-S16`)** | Greps `Text("Tip:` and `Text("Offline` universally | False-positives on legitimate copy (e.g., `"Tip: $5.00"` in a dining app, `"Offline Downloads"` in a media app) and penalizes online-first apps that *should* surface connectivity loss | Gate offline-badge checks on `PRODUCT.md` `offline_posture: offline-first`; replace literal grep with structural toolbar/footer heuristics |
| **Universal Offline Penalty** | `critique.md` & `rules/AGENTS.md` cap Restraint ≤3/5 for global `Offline` indicators | Only valid for offline-first apps; banking, chat, live transit, and multiplayer apps need honest connectivity state | Make Restraint offline rule explicitly conditional on `PRODUCT.md` connectivity posture |
| **Context-blind `LK-S07` (`*.circle` / `*.square`)** | Flags every `.circle` / `.square` SF Symbol anywhere in a file | `checkmark.circle.fill` in list rows or `info.circle` in status footers is canonical; only double-encapsulated toolbar/glass buttons are wrong | AST rule scopes check strictly to symbols inside `.toolbar`, `ToolbarItem`, `.glassEffect`, or circular `.buttonStyle` |
| **Context-blind `LK-S08` (`.safeAreaInset`)** | Flags every `.safeAreaInset(` call | Canonical for mini-players, search/filter accessories, and bottom bars on main views; only wrong as a pinned Save bar inside a `.sheet` | AST rule flags `.safeAreaInset(edge: .bottom)` only inside `.sheet` / `.fullScreenCover` / modal `Form` contexts |
| **Context-blind `LK-S12` / `LK-S13`** | Flags any hex/RGB literal anywhere and magic numbers `34\|47\|54\|59` on `.padding` | False-positives on color utilities, previews, hex parsers, and legitimate spacing constants | AST rule scopes color checks to SwiftUI View modifiers + adds dedicated `Assets.xcassets` audit; replaces magic-number grep with safe-area anti-pattern patterns |
| **Ungated iOS 26/27 API checks (`LK-S10`, `glass`, `polish`)** | Flags `AnimatablePair` and prescribes `@Animatable` / `ConcentricRectangle` / `GlassEffectContainer` everywhere | False-positives on production apps with `IPHONEOS_DEPLOYMENT_TARGET` 17.0 or 18.0 | Auto-detect deployment target from `.xcodeproj` / `Package.swift` / `PRODUCT.md`; gate iOS 26+ rules cleanly |
| **Mandatory iPhone Duo in minimum audit matrix** | `audit.md`, `adapt.md`, `AGENTS.md` require unfolded iPhone Duo on every audited screen | Most iOS teams target iPhone + (optionally) iPad; forcing Duo creates friction and unavailable-runtime noise | Default matrix: Compact iPhone (Light, Dark, Elevated Dark, AX2/AX3, VoiceOver) + iPad Split View if targeted; iPhone Duo runs when declared in `PRODUCT.md` or detected |
| **PageOne-specific examples across playbooks** | Repeated references to `BookRowView`, `LibraryView`, `"+42 pages"`, orange Sign-in-with-Apple | Makes playbooks feel tailored to one reading app instead of general iOS craft | Generalize examples across diverse native iOS domains (productivity, media, finance, commerce, health) |
| **Non-native `compare.md` tooling** | Suggests *"macOS Python/Pillow"* (not shipped on macOS) and manual `git stash` flipping | Fragile, requires third-party Python deps, risks messy working trees | Native `lickable compare` Swift/CoreGraphics contact-sheet compositor + HTML gallery (M3), plus optional `#if DEBUG` variant switcher |
| **Live Activities bundled in `harden.md`** | Section 6 of `harden.md` covers ActivityKit / Dynamic Island | Most apps don't ship Live Activities; meanwhile Widgets, Control Center, and App Intents Snippets have no home | Extract into dedicated optional `surfaces` playbook (Widgets, Live Activities, Dynamic Island, Control Center, Interactive Snippets) |
| **Reactive anti-Impeccable framing in `SKILL.md`** | Core skill repeatedly warns against browser tooling, web `PostToolUse` hooks, and stale `DESIGN.md` | Wastes core prompt tokens on web baggage | Move legacy web-`DESIGN.md` migration notes exclusively to `init.md`; keep `SKILL.md` 100% Apple-native |

---

## 2. Impeccable Parity & Native iOS Command Vocabulary

Lickable adopts Impeccable's full, expressive verb vocabulary — keeping every command that elevates native iOS craft, adapting web-native concepts into Apple idioms, and discarding web-only clutter.

### Complete Command Map (~20 Verbs, Grouped by Lifecycle)

| Lifecycle | Command | Impeccable Counterpart | Status | Native iOS Responsibility |
| :--- | :--- | :--- | :--- | :--- |
| **Setup** | `init` | `/init` | Existing → **Upgrade** | Inspect repo + run hybrid tool discovery (`.lickable/env.json`), scaffold `PRODUCT.md` + `BRAND.md` (YAML frontmatter), detect legacy web `DESIGN.md` conflicts |
| **Setup** | `document` | `/document` | **New (M2)** | Reverse-engineer / sync `BRAND.md` from existing `Assets.xcassets`, `Info.plist` fonts, `AccentColor`, `ButtonStyle`s, and navigation shell on brownfield apps |
| **Setup** | `doctor` | `impeccable status` | **New (M1)** | Probe Xcode, Swift, Simulators, FlowDeck, RocketSim, PhoneRig, Sosumi, Xcode bundled docs, and installed Apple skills (`--json` + human summary) |
| **Plan** | `shape` | `/shape` | **New (M2)** | Pre-code UX & SwiftUI architecture brief: navigation topology (`TabView` vs `NavigationSplitView`), modality (push vs sheet vs inspector), empty/loading/error states, HIG check |
| **Review** | `audit` | `/audit` + `detect` | Existing → **Upgrade** | Run AST-backed `lickable detect` + `lickable contrast` + deployment-aware live Simulator matrix + live VoiceOver AX tree audit |
| **Review** | `critique` | `/critique` | Existing → **Upgrade** | 7-pillar Apple HIG UX critique (`LK-01`, …) with connectivity-aware Restraint Penalty and `"What's Already Working"` protection |
| **Refine** | `distill` | `/distill` + `/quieter` | **New (M2)** | Dedicated Cupertino subtraction pass: delete redundant chrome, collapse overloaded toolbars into `Menu`, simplify crowded rows, quiet visual noise |
| **Refine** | `clarify` | `/clarify` | **New (M2)** | Apple HIG microcopy & localization: verb-specific destructive buttons (`"Delete Note"`), 1-word tab labels, `ContentUnavailableView` prose, VoiceOver labels/values, String Catalogs (`LocalizedStringResource`) |
| **Refine** | `onboard` | `/onboard` | **New (M2)** | First-run craft: value-first entry (no mandatory walls), just-in-time permission priming (Push/Photos/Camera/Location), native `TipKit` (canonical replacement for inline tips), warm empty states |
| **Refine** | `extract` | `/extract` | **New (M2)** | Extract repeated inline modifiers into Asset Catalog color sets, semantic `ButtonStyle`/`LabelStyle`/`GroupBoxStyle`, custom `ViewModifier`s, and `@Entry` environment keys |
| **Refine** | `palette` | `/colorize` | **New (M2)** | Semantic surface & color craft: Asset Catalog Light/Dark/Elevated Dark/Increased Contrast tuning, WCAG AA/AAA verification via `lickable contrast`, tint restraint |
| **Refine** | `typeset` | `/typeset` | **New (M2)** | Typography & symbol voice: Dynamic Type hierarchy, `.fontDesign`, `@ScaledMetric`, optical line lengths (`maxWidth` on iPad/Duo), SF Symbol weight & rendering mode harmony |
| **Refine** | `glass` | *(Lickable exclusive)* | Existing → **Upgrade** | iOS 26+ Liquid Glass layer separation, `GlassEffectContainer`, bare SF Symbols, tint restraint, media scrims, `Reduce Transparency` parity *(auto-skipped on iOS <26)* |
| **Refine** | `adapt` | `/adapt` | Existing → **Upgrade** | Continuous resizability (`AnyLayout`, `ViewThatFits`, `GridItem(.adaptive)`, `NavigationSplitView`), iPad Split View/Stage Manager, and opt-in iPhone Duo posture continuity |
| **Refine** | `feel` | `/animate` | Existing → **Keep** | Fluid spring physics (`.snappy`/`.smooth`), `.contentTransition(.numericText())`, `.sensoryFeedback`, SF Symbol effects, `@Animatable` (iOS 26+), `Reduce Motion` parity |
| **Refine** | `delight` | `/bolder` + `/delight` + `/overdrive` | **New (M2)** | Craft elevation **strictly budgeted to the 1–2 `BRAND.md` Signature Moments**: Metal `colorEffect`/`layerEffect` shaders, `MeshGradient`, `scrollTransition`, zoom transitions (`matchedTransitionSource`), App Icon & layered glass icon craft |
| **Refine** | `optimize` | `/optimize` | **New (M2)** | 120fps ProMotion feel: `@Observable` invalidation hygiene, `ForEach` identity, async image caching/decoding, scroll smoothness *(cooperates closely with `swiftui-specialist`)* |
| **Refine** | `polish` | `/polish` | Existing → **Keep** | Final surgical pre-ship finish on one screen/flow: optical alignment, concentric radii, zero-jump transitions, press states, loading/image placeholders |
| **Refine** | `harden` | `/harden` | Existing → **Trim** | Offline resilience, `.interactiveDismissDisabled` dirty-form guards, complete `UndoManager` restoration, keyboard/hardware-keyboard ergonomics, AX/VoiceOver tree hygiene *(Live Activities moved to `surfaces`)* |
| **Refine** | `surfaces` | *(Lickable exclusive)* | **New (M2)** | System extensions & glanceable surfaces: WidgetKit, ActivityKit Live Activities & Dynamic Island, Control Center controls, App Intents & Interactive Snippets |
| **Verify** | `compare` | `/generate` | Existing → **Upgrade** | Side-by-side Simulator A/B visual comparison using native CoreGraphics contact sheets + HTML review gallery |
| **Verify** | `live` | `/live` | **New (M3)** | Optional `#if DEBUG` in-app variant switcher overlay allowing interactive A/B/C toggling directly inside the running iOS Simulator, writing the chosen variant cleanly back to Swift source |

### Intentionally Excluded Web-Only Features
- Browser DOM overlays / CSS injection (replaced by `compare` + `#if DEBUG` `live` switcher)
- Separate `bolder` vs `overdrive` vs `delight` (consolidated into Signature-Moment-budgeted `delight` so global chrome never breaks the Cupertino Craft Floor)
- Separate `quieter` vs `distill` (consolidated into `distill`)
- Web `PostToolUse` hooks on `.tsx`/`.css` and web anti-patterns (Inter font ban, Tailwind classes, purple gradients)

---

## 3. Authoritative Apple Resource Routing

Instead of duplicating Apple APIs or letting rules drift behind new Xcode releases, Lickable treats **Apple's own documentation and skills as live authoritative sources** in a 3-tier resolution cascade:

### Tier 1 — Local On-Disk Xcode & Installed Apple Skills (Offline, Zero Latency)
Discovered automatically by `lickable doctor`:
1. **Xcode Bundled Documentation:**
   `$(xcode-select -p)/../PlugIns/IDEIntelligenceChat.framework/Versions/A/Resources/AdditionalDocumentation/*.md`
   *(Ships directly inside Xcode — e.g., `SwiftUI-Implementing-Liquid-Glass-Design.md`, `SwiftUI-New-Toolbar-Features.md`, `WidgetKit-Implementing-Liquid-Glass-Design.md`, `SwiftUI-Styled-Text-Editing.md`, `Implementing-Assistive-Access-in-iOS.md`, `AppIntents-Updates.md`.)*
2. **Installed Apple & Specialist Agent Skills:**
   Scan `~/.agents/skills/`, `~/.claude/skills/`, `~/.gemini/config/plugins/`, and Xcode-exported skill directories for:
   - `swiftui-specialist`, `swiftui-whats-new-27`, `swiftui-liquid-glass`, `swiftui-iphone-duo`, `swiftui-pro`
   - `app-resizability`, `app-intents-specialist`, `app-intents-whats-new-27`, `photokit`, `building-document-based-swiftui-applications`

### Tier 2 — Direct Apple `.md` Endpoints (Zero Extra Tooling Required)
When a pass needs exact HIG rules or symbol semantics not covered locally, Lickable playbooks direct the agent to fetch Apple's native Markdown endpoints:
- **Apple API Reference:** `https://developer.apple.com/documentation/{framework}/{symbol}.md`
- **Human Interface Guidelines & Tutorials:** `https://developer.apple.com/tutorials/data/design/human-interface-guidelines/{topic}.md` *(with `.json` fallback if a landing page has no `.md`)*

### Tier 3 — Sosumi Booster (Optional CLI / MCP / Web)
When `sosumi` CLI, Sosumi MCP (`https://sosumi.ai/mcp`), or the `sosumi` skill is detected by `lickable doctor`, playbooks prefer Sosumi for:
- Full-text search across Apple docs & HIG (`searchAppleDocumentation`)
- WWDC session transcripts (`fetchAppleVideoTranscript`)
- External Swift-DocC packages (`fetchExternalDocumentation`)

### Playbook-to-Apple-Resource Routing Examples
| Lickable Pass | Primary Local Xcode Doc / Skill | Primary Apple HIG `.md` Topic |
| :--- | :--- | :--- |
| `glass` | `SwiftUI-Implementing-Liquid-Glass-Design.md`, `swiftui-liquid-glass` | `materials`, `toolbars`, `tab-bars` |
| `shape` | `SwiftUI-New-Toolbar-Features.md`, `swiftui-specialist` | `navigation-and-search`, `modality`, `lists-and-tables`, `sheets` |
| `clarify` | `swiftui-specialist` (localization) | `writing`, `alerts`, `action-sheets`, `inclusion` |
| `onboard` | `TipKit` docs | `onboarding`, `privacy`, `accessing-private-data` |
| `adapt` | `app-resizability`, `swiftui-iphone-duo` | `layout`, `split-views`, `multitasking` |
| `palette` / `typeset` | `swiftui-specialist` | `color`, `dark-mode`, `typography`, `sf-symbols` |
| `surfaces` | `WidgetKit-Implementing-Liquid-Glass-Design.md`, `app-intents-specialist` | `widgets`, `live-activities`, `controls`, `app-shortcuts` |
| `harden` | `Implementing-Assistive-Access-in-iOS.md` | `accessibility`, `undo-and-redo`, `keyboards` |

---

## 4. Swift CLI Architecture & Script Rewrite (`cli/`)

### Why Swift Over Bash and Rust
- **Universal zero-friction toolchain:** Every native iOS developer already has Xcode + Swift installed (unlike Rust/`cargo`).
- **True Swift AST via `swift-syntax`:** Eliminates multi-line misses, comment/string/`#Preview` false positives, and unlocks context-aware SwiftUI rules (e.g., checking modifier ancestry inside `.toolbar`, `.sheet`, `List`, or `GlassEffectContainer`).
- **Native Apple frameworks built-in:** `CoreGraphics` + `ImageIO` + `CoreText` for fast side-by-side contact sheet rendering (`compare`) with zero Python/Node dependencies; `Foundation` for `Assets.xcassets`, `Info.plist`, `.pbxproj`, and `xcrun simctl list --json`.
- **Contributor alignment:** iOS/SwiftUI engineers can read, test, and contribute AST rules in Swift.

### Monorepo Layout
```text
Lickable/
├── plugin.json
├── README.md
├── CHARTER.md
├── ROADMAP.md
├── assets/
│   └── logo.png
├── rules/
│   └── AGENTS.md
├── cli/                                  # SwiftPM package (version-locked with skills)
│   ├── Package.swift                     # Dependencies: swift-syntax, swift-argument-parser
│   ├── Sources/
│   │   ├── LickableCLI/                  # Subcommands: detect, doctor, contrast, ignores, context, compare, install, update
│   │   ├── LickableCore/                 # Project inspector (.pbxproj/Package.swift/PRODUCT.md/BRAND.md), config & ignore engine
│   │   ├── LickableDiscovery/            # Modular ToolProbe protocol, DiscoveryRegistry & 1-file-per-tool Probes/
│   │   │   ├── ToolProbe.swift
│   │   │   ├── DiscoveryRegistry.swift
│   │   │   └── Probes/                   # FlowDeckProbe, RocketSimProbe, PhoneRigMCPProbe, XcodeMCPProbe, SosumiProbe, XcodeDocsProbe, SimctlProbe, AppleSkillsProbe, ...
│   │   ├── LickableRules/                # Modular LickableRule protocol, Licks (rule packs), single-pass AST RuleEngine
│   │   │   ├── LickableRule.swift
│   │   │   ├── Lick.swift                # Composable rule-pack definition ("Lick") & built-in Lick registry
│   │   │   ├── RuleEngine.swift
│   │   │   └── Licks/                    # 1-file-per-rule grouped by Lick (CoreIOS/, LiquidGlass/, IPhoneDuo/, Accessibility/, Restraint/, AssetContrast/, ...)
│   │   └── LickableMedia/                # CoreGraphics/ImageIO contact sheet compositor & HTML review gallery generator
│   └── Tests/
│       ├── LickableDiscoveryTests/       # Isolated mock-environment tests per ToolProbe
│       └── LickableRulesTests/           # Positive/negative SwiftUI AST & Asset Catalog fixtures per rule
└── skills/
    └── lickable/
        ├── SKILL.md                      # Lean router + Apple resource cascade
        ├── references/                   # ~20 focused lifecycle playbooks (progressive disclosure)
        └── scripts/
            └── lickable                  # Self-bootstrapping shim script
```

### Modular Architecture: Rules Engine & Tool Discovery

#### 1. Modular Rules Engine (`LickableRules`)
No monolithic `SyntaxVisitor` with dozens of inline branches. Every rule is a self-contained module:
- **Protocol Contract (`LickableRule` & `AssetRule`):**
  - `id: RuleID` (e.g., `"LK-G01"`)
  - `category: RuleCategory` (`surfaces`, `liquidGlass`, `sheetsAndKeyboard`, `adaptivity`, `typography`, `accessibility`, `identityAndPerf`, `restraint`, `assetCatalog`)
  - `defaultSeverity: Severity` (`error` | `warn` | `info`)
  - `applicability: RuleApplicability` (`minIOSVersion`, `platforms`, `requiresOfflineFirst`, `optInTargets` such as `.iPhoneDuo`)
  - `appleDocRef: AppleDocRef?` (points directly to the authoritative Apple HIG `.md` topic or Xcode `AdditionalDocumentation` guide)
  - `evaluate(in: FileContext) -> [Finding]`
- **Composable Rule Packs ("Licks"):** Rules compose into opt-in/auto-selected **Licks** (`core-ios`, `liquid-glass`, `iphone-duo`, `accessibility`, `restraint`, `asset-contrast`, and v1.0 `macos`/`watchos`/`visionos` Licks). Projects can enable/disable Licks or override severities in `.lickable/config.json` (or via `--licks`) without modifying the CLI.
- **Single-Pass Parallel Dispatch:** `RuleEngine` parses each `.swift` file **once** into a `SourceFileSyntax` tree and fans active rules out concurrently (`TaskGroup`), preserving 1-file-per-rule isolation with fast scans.
- **1-to-1 Test Fixtures:** Every rule ships with colocated positive/negative fixtures in `LickableRulesTests/Fixtures/<RuleID>/` so adding or modifying a rule never touches unrelated rules.

#### 2. Modular Tool Discovery (`LickableDiscovery`)
No hardcoded `if flowdeck ... else if rocketsim ...` monolith in `doctor`. Every tool or resource source is an isolated probe:
- **Protocol Contract (`ToolProbe: Sendable`):**
  - `id: String` (e.g., `"flowdeck"`, `"rocketsim"`, `"phonerig"`, `"xcode-mcp"`, `"sosumi"`, `"xcode-docs"`, `"simctl"`, `"apple-skills"`)
  - `capabilities: Set<ToolCapability>` (`buildAndRun`, `simulatorLifecycle`, `screenshots`, `accessibilityTree`, `uiAutomation`, `appleDocs`, `linting`)
  - `defaultPriority: [ToolCapability: Int]`
  - `probe(in: DiscoveryContext) async -> ProbeResult`
- **Concurrent `DiscoveryRegistry`:** Runs all registered built-in probes in parallel (`TaskGroup`), merges runtime MCP detections supplied by the active AI agent, and computes capability-ordered adapter lists automatically.
- **Declarative Extensibility:** Users or teams can register additional local CLI/MCP tools (e.g., internal simulator harnesses, `idb`, `axe`, custom MCP servers) via `.lickable/probes.json` or `~/.config/lickable/probes.json` without recompiling `lickable`.

### Self-Bootstrapping Distribution (Zero Two-Engine Drift)
We will **not** maintain two diverging 60-rule scanners in Swift and bash. Instead:
1. **Primary install:** `brew install peterfriese/tap/lickable` (or signed universal macOS binary from GitHub Releases attached to each repo tag).
2. **Universal skill shim (`skills/lickable/scripts/lickable`):**
   - Step 1: If `lickable` is on `PATH` and matches the skill's minimum version, `exec lickable "$@"`.
   - Step 2: Check cached binary at `~/.cache/lickable/bin/<version>/lickable`.
   - Step 3: If missing and online (and not disabled via `LICKABLE_NO_DOWNLOAD=1`), download the signed universal macOS tarball from GitHub Releases, verify its embedded SHA-256 checksum, cache it, and execute.
   - Step 4: If offline or download is declined, print clear `brew install` / `swift build` instructions and offer a tiny (~10-check) emergency smoke check so basic triage never hard-crashes.

### Swift CLI Subcommand Surface
| Command | Purpose |
| :--- | :--- |
| `lickable detect [path]` | AST-backed static scanner (`--format markdown\|json\|sarif`, `--severity`, `--strict`, `--ios-version`, `--licks`, `--include-tests`, `--self-test`). Auto-reads deployment target, active Licks, and `.lickable/ignores.json`. |
| `lickable licks [--json]` | Lists available Licks (rule packs), which Licks are active for the current project's deployment target/config, and the rules inside each Lick. |
| `lickable doctor [--json]` | Probes Xcode, Swift, Simulators, FlowDeck, RocketSim, PhoneRig, Sosumi, `AdditionalDocumentation`, cooperating skills, and repo contracts (`PRODUCT.md`/`BRAND.md`). |
| `lickable contrast [path]` | Parses all `Assets.xcassets/**/*.colorset/Contents.json` and computes WCAG 2.1 AA/AAA contrast ratios across Light, Dark, Elevated Dark, and High Contrast appearances against semantic system grounds. |
| `lickable ignores [list\|add\|prune\|verify]` | Manages structured ignore entries in `.lickable/ignores.json` (each requiring a `reason` and optional `signatureMoment` link to `BRAND.md`) and detects stale ignores whose lines/files no longer match. |
| `lickable context [--format markdown\|json]` | Emits a token-efficient project summary (`PRODUCT.md` + `BRAND.md` frontmatter + detected deployment targets + available simulator tools) for any AI agent session. |
| `lickable compare` | Native CoreGraphics compositor: takes paired Variant A / Variant B Simulator PNGs (Light, Dark, AX, iPad/Duo) and emits labeled side-by-side contact sheet PNGs + an interactive single-file HTML gallery. |
| `lickable install` / `lickable update` | Detects installed coding agent harnesses (Antigravity, Claude Code, Cursor, Codex, OpenCode) and installs/updates Lickable skills, rules, and plugin links cleanly. |

### AST Rule Expansion Plan (16 Regexes → 50+ Context-Aware SwiftSyntax Rules)
Rules are grouped by category, tagged with `minOS` (e.g., `iOS 17`, `iOS 26`), `requiresOfflineFirst`, and `severity`:
- **Surfaces & Chrome (`LK-S01`…):** `.scrollContentBackground(.hidden)`, single-column `ScrollView`/`LazyVStack` card-list heuristics, custom `SignInWithApple` button heuristics, hardcoded non-semantic surface colors inside View modifiers, manual `Divider()` inside `List`.
- **Liquid Glass (`LK-G01`…, auto-gated `iOS 26+`):** Pre-enclosed `*.circle`/`*.square` SF Symbols *inside* `.toolbar` / `ToolbarItem` / `.glassEffect`, `.glassEffect()` on `List` rows/content, stacked `.glassEffect` + `.ultraThinMaterial`, adjacent floating glass controls missing `GlassEffectContainer`, over-tinted glass buttons.
- **Sheets, Toolbars & Keyboard (`LK-K01`…):** `ToolbarItemGroup(placement: .keyboard)` (including multi-line!), `.safeAreaInset(edge: .bottom)` *inside* `.sheet` / `.fullScreenCover`, modal editors with `@State` draft bindings missing `.interactiveDismissDisabled`, destructive `.alert`/`.confirmationDialog` actions missing `.destructive` role or using vague `"OK"`/`"Yes"` labels.
- **Adaptivity & Resizability (`LK-A01`…):** `UIScreen.main`, `UIDevice.current.userInterfaceIdiom`/`.orientation`, `statusBarOrientation`/`interfaceOrientation`, hardcoded fixed-column `LazyVGrid` without `.adaptive`, `if horizontalSizeClass == .compact { VStack } else { HStack }` state-destroying swaps (suggest `AnyLayout`), hardcoded bezel offsets.
- **Typography, Layout & Contrast (`LK-T01`…):** `.system(size:)` fixed fonts, `.caption2` on interactive controls, `GeometryReader` inside `ProgressView`-like bars, vertically centered `HStack`s with multi-line text + media, missing `.monospacedDigit()` on timers/counters, `Assets.xcassets` WCAG AA contrast failures (`lickable contrast`).
- **Accessibility & VoiceOver (`LK-X01`…):** Icon-only `Button` without `Label` or `.accessibilityLabel`, sub-44pt explicit `.frame(width:/height:)` on `Button`/`Toggle`, missing `accessibilityReduceMotion` fallback alongside spatial animations, `.buttonStyle(.plain)` without `.contentShape`.
- **SwiftUI Identity, Motion & Perf (`LK-P01`…):** `ForEach(...enumerated())`, `ForEach` with unstable `id: \.self` on non-primitive models, bare implicit `.animation(_:)` without `value:`, legacy `UIImpactFeedbackGenerator`/`UINotificationFeedbackGenerator`, legacy `AnimatablePair` (`iOS 26+`), `AnyView` inside `ForEach`/`List`.
- **Restraint (`LK-R01`…):** Connectivity-aware offline chrome checks (active only when `PRODUCT.md` declares `offline_posture: offline-first`), inline dismissible tip footers (suggest `TipKit` when genuinely needed).

---

## 5. Installation & Modular Hybrid Tool Discovery Flow

### The 4 Modular Probe Categories (`LickableDiscovery` → `lickable doctor --json`)
Each tool or resource below is implemented as an independent `ToolProbe` registered with `DiscoveryRegistry` (plus optional declarative custom probes from `.lickable/probes.json`):

1. **CLI Verification & Lint Tools (via `PATH` + `--version`):**
   - `flowdeck` (Apple build/run/simulator/UI automation)
   - `rocketsim` (fast AX snapshots, element-ID taps, screen-hash race protection)
   - `xcodebuild`, `xcrun simctl` (universal fallback)
   - `sosumi` (Apple docs/HIG/WWDC CLI)
   - Optional Swift linters: `swiftlint`, `swiftformat`, `periphery`
2. **MCP Servers (Hybrid: Read-Only Config Probe + Agent Runtime Merge):**
   - `lickable doctor` inspects known harness configs read-only (`~/.gemini/antigravity/mcp_config.json`, `~/.claude.json`, `~/.cursor/mcp.json`, project `.mcp.json`) for `phonerig`, `sosumi`, `flowdeck`, and Xcode MCP (`xcrun mcpbridge`).
   - During `lickable init`, the running agent also checks its **live runtime tool list** (catching plugin-provided MCPs like `phonerig_phonerig` that aren't in static JSON files) and merges them into `.lickable/env.json`.
3. **Xcode, SDKs, Simulators & Bundled Docs:**
   - Active Xcode path (`xcode-select -p`) & version (`xcodebuild -version`)
   - Installed `AdditionalDocumentation/*.md` path and count
   - Installed iOS / iPadOS / iPhone Duo Simulator runtimes and device profiles (`xcrun simctl list devices runtimes --json`)
   - Project deployment targets parsed from `.xcodeproj/project.pbxproj` or `Package.swift`
4. **Cooperating Agent Skills:**
   - Scans `~/.agents/skills/`, `~/.claude/skills/`, `~/.gemini/config/plugins/`, and Xcode skill locations for Apple framework skills (`swiftui-specialist`, `swiftui-whats-new-27`, `swiftui-liquid-glass`, `swiftui-iphone-duo`, `app-resizability`, `app-intents-specialist`, `photokit`, `flowdeck`, `rocketsim`, `sosumi`).

### Machine-Local Cache (`.lickable/env.json` — Gitignored)
`lickable init` automatically adds `.lickable/env.json` to `.gitignore` (while allowing `.lickable/ignores.json` to be committed):

```json
{
  "schemaVersion": 1,
  "discoveredAt": "2026-12-27T13:30:00Z",
  "xcode": {
    "version": "27.2",
    "developerDir": "/Applications/Xcode-27.2.0.app/Contents/Developer",
    "additionalDocsPath": "/Applications/Xcode-27.2.0.app/Contents/PlugIns/IDEIntelligenceChat.framework/Versions/A/Resources/AdditionalDocumentation"
  },
  "project": {
    "minIOSVersion": "26.0",
    "liquidGlassEnabled": true,
    "targetsIPad": true,
    "targetsIPhoneDuo": false
  },
  "adapters": {
    "buildAndRun": ["flowdeck", "xcodebuild"],
    "accessibilityTree": ["phonerig", "flowdeck", "simctl"],
    "screenshots": ["flowdeck", "phonerig", "simctl"],
    "appleDocs": ["xcode-local", "sosumi-skill", "apple-md-endpoints"]
  },
  "tools": {
    "flowdeck": { "available": true, "via": "cli", "path": "/Users/.../.local/bin/flowdeck" },
    "rocketsim": { "available": false },
    "phonerig": { "available": true, "via": "mcp" },
    "sosumi": { "available": true, "via": "skill" }
  },
  "cooperatingSkills": [
    "swiftui-specialist",
    "swiftui-whats-new-27",
    "swiftui-liquid-glass",
    "app-resizability",
    "flowdeck",
    "sosumi"
  ],
  "simulators": {
    "compactIPhone": "iPhone 17 Pro",
    "iPad": "iPad Pro 13-inch (M5)",
    "iPhoneDuo": null
  }
}
```

### Capability-Based Adapter Routing
Instead of a rigid single priority list, playbooks route each verification step to the **best available tool for that specific job**:
- **Build / Launch / Simulator Lifecycle:** `flowdeck` → `xcodebuild` + `xcrun simctl`
- **VoiceOver AX Tree & Element-ID Interaction:** `rocketsim` → `phonerig` (`get_ui_tree`) → `flowdeck ui` → Xcode Accessibility Inspector guidance
- **Screenshots & Appearance/Dynamic Type Matrix:** `flowdeck` → `phonerig` → `rocketsim` → `xcrun simctl io/ui`
- **Apple HIG & Framework Lookup:** Local `Xcode AdditionalDocumentation` & installed Apple skills → `sosumi` (MCP/CLI) → direct `developer.apple.com/.../*.md` endpoints

---

## 6. Phased Release Roadmap

### Milestone 1 — `v0.2.0`: Clean Native Floor, Apple Resource Routing & Swift CLI Core ✅ *(Shipped)*
**Goal:** Eliminate v0.1.0 over-fitting, establish the Swift AST CLI foundation, and wire automatic tool & Apple resource discovery.

- **Cleanup & Generalization:**
  - Remove PageOne-specific examples and universal offline-badge assumptions across `rules/AGENTS.md`, `SKILL.md`, `critique.md`, `polish.md`, `anti-patterns.md`.
  - Make iPhone Duo opt-in / auto-detected in `audit.md`, `adapt.md`, `AGENTS.md`.
  - Gate Liquid Glass & iOS 26+ rules on project deployment target (`PRODUCT.md` / `.pbxproj` / `Package.swift`).
  - Isolate legacy web `DESIGN.md` migration guidance strictly to `init.md`.
  - Add structured YAML frontmatter templates to `PRODUCT.md` and `BRAND.md` in `init.md`.
- **Apple Resource Integration:**
  - Document the 3-tier Apple resource cascade (Xcode `AdditionalDocumentation/*.md` + Apple skills → `developer.apple.com/.../*.md` HIG/API endpoints → `sosumi`) in `SKILL.md` and wire topic mappings into playbooks.
- **Swift CLI Core (`cli/`):**
  - Initialize `cli/Package.swift` with modular targets: `LickableCLI`, `LickableCore`, `LickableDiscovery`, `LickableRules`, `LickableDiscoveryTests`, and `LickableRulesTests` (using `swift-syntax` + `swift-argument-parser`).
  - Build `LickableDiscovery`: `ToolProbe` protocol, concurrent `DiscoveryRegistry`, declarative custom probe support (`.lickable/probes.json`), and individual probes for Xcode, Simulators, FlowDeck, RocketSim, PhoneRig MCP, Xcode MCP, Sosumi, `AdditionalDocumentation`, cooperating Apple skills, and Swift linters (`lickable doctor [--json]`).
  - Build `LickableRules`: `LickableRule` protocol, composable **Licks** (`Lick` rule packs: `core-ios`, `liquid-glass`, `iphone-duo`, `accessibility`, `restraint`), `.lickable/config.json` Lick/severity overrides, `lickable licks`, and single-pass `RuleEngine`.
  - Port & upgrade `LK-S01`..`LK-S16` into 1-file-per-rule `swift-syntax` modules + expand to **35+ initial AST rules** (fixing `LK-S07`, `LK-S08`, `LK-S10`, `LK-S12`, `LK-S13`, `LK-S16`, multi-line modifiers, `#Preview` handling).
  - Implement `lickable ignores` (`.lickable/ignores.json` with rationale + stale-ignore pruning) and `lickable context`.
  - Replace `swiftui-audit-scan.sh` with the self-bootstrapping `skills/lickable/scripts/lickable` shim + GitHub Actions universal macOS binary release pipeline & Homebrew tap formula.
  - Upgrade `init.md` to execute hybrid discovery and write gitignored `.lickable/env.json`.
- **Exit Criteria:** Adding a new probe or AST rule requires only adding a single file + fixture test and registering it in its Lick/registry; `swift test` passes 100% of probe mocks and rule fixtures; `lickable doctor --json` accurately detects FlowDeck/RocketSim/PhoneRig/Xcode docs/Simulators on macOS; zero PageOne-specific false positives on clean iOS 18 and iOS 26 sample apps.

---

### Milestone 2 — `v0.3.0`: Full Craft Vocabulary & Asset Catalog Contrast Engine ✅ *(Shipped)*
**Goal:** Close every high-value Impeccable gap with native Apple playbooks and real mathematical color-contrast auditing.

- **New Native Craft Playbooks (`skills/lickable/references/`):**
  - `shape.md` — Pre-code SwiftUI UX & navigation architecture brief
  - `distill.md` — Dedicated Cupertino subtraction & decluttering pass
  - `clarify.md` — Apple HIG microcopy, destructive-action wording, VoiceOver labels, String Catalogs
  - `onboard.md` — Value-first launch, permission priming, native `TipKit`, `ContentUnavailableView`
  - `extract.md` — Design system extraction (`Assets.xcassets`, `ButtonStyle`/`LabelStyle`, `ViewModifier`, `@Entry`)
  - `document.md` — Reverse-engineer & sync `BRAND.md` from existing SwiftUI code & Asset Catalogs
  - `palette.md` — Semantic surfaces, Light/Dark/Elevated Dark/High Contrast tuning
  - `typeset.md` — Dynamic Type, `.fontDesign`, `@ScaledMetric`, SF Symbol harmony, readable widths
  - `delight.md` — Signature-Moment-budgeted craft elevation (Metal shaders, `MeshGradient`, `scrollTransition`, zoom transitions, App Icon craft)
  - `optimize.md` — 120fps ProMotion rendering, `@Observable` granularity, async image caching (cooperating with `swiftui-specialist`)
  - `surfaces.md` — Optional pass for Widgets, Live Activities / Dynamic Island (moved out of `harden.md`), Control Center, and App Intents / Interactive Snippets
- **Swift CLI Expansion:**
  - Implement `lickable contrast` — parses `Assets.xcassets/**/*.colorset/Contents.json`, computes WCAG 2.1 AA/AAA ratios across Light, Dark, Elevated Dark, and Increased Contrast against Apple semantic system surfaces.
  - Expand `LickableRules` to **50–60+ AST rules** (adding Accessibility, Microcopy/Destructive-Role, Identity/Performance, and Asset Catalog checks) + SARIF output (`--format sarif`) for Xcode/GitHub PR annotations.
- **Exit Criteria:** All ~20 commands wired in `SKILL.md` with progressive disclosure and Apple HIG `.md` mappings; `lickable contrast` catches real Light/Dark contrast failures in sample `.xcassets`.

---

### Milestone 3 — `v0.4.0`: Native Visual Iteration & Multi-Harness Distribution ✅ *(Shipped)*
**Goal:** Deliver Lickable's native counterpart to Impeccable `/live` and make installation seamless across every major coding agent harness.

- **Phase 1 Visual Comparison (`lickable compare`):**
  - Implement `LickableMedia` in Swift (`CoreGraphics` + `ImageIO` + `CoreText`) to stitch Variant A vs. Variant B Simulator screenshots into crisp labeled contact sheets (Light, Dark, AX, iPad/Duo) with zero Python/Node dependencies.
  - Emit a self-contained interactive HTML review gallery (side-by-side slider + toggle modes + pillar checklist) alongside artifact Markdown output.
  - Add SwiftUI `#Preview` variant gallery recipe for fast component-level comparisons without mutating app navigation.
- **Phase 2 Live In-App Variant Switcher (`live.md`):**
  - Playbook + lightweight zero-dependency `#if DEBUG` SwiftUI floating variant switcher (`.lickableVariant(...)` harness) allowing interactive A/B/C tapping directly inside the running Simulator, followed by clean automatic teardown once the winning variant is chosen.
- **Multi-Harness Installer & Updater (`lickable install` / `lickable update`):**
  - Auto-detect installed coding harnesses (**Antigravity**, **Claude Code**, **Cursor**, **Codex**, **OpenCode**) and install/sync `skills/lickable`, `rules/AGENTS.md`, and `plugin.json` cleanly in one command.
- **Exit Criteria:** `lickable compare` generates publication-grade contact sheets + HTML gallery natively via CoreGraphics; `lickable install` cleanly configures at least Antigravity, Claude Code, Cursor, and Codex; `live` round-trips a variant selection cleanly with zero leftover `#if DEBUG` scaffolding.

---

### Milestone 4 — `v1.0.0`: Full Apple Ecosystem Overlays ✅ *(Shipped)*
**Goal:** Extend Lickable's shared Cupertino Craft Floor across Apple's full platform family via modular platform overlays (zero rewrite of core playbooks).

- **Platform Overlays (`skills/lickable/references/platforms/`):**
  - `macos.md` — Pointer hover/focus rings, menu bar `Commands`, `Settings` scenes, customizable toolbars, multi-window restoration, compact pointer density
  - `watchos.md` — Digital Crown ergonomics, OLED black-ground discipline, Smart Stack widgets, glanceable wrist-raise hierarchy
  - `visionos.md` — Glassmorphic spatial depth, `.hoverEffect`, ornaments, comfort viewing angles, spatial audio feedback
- **Swift CLI Multi-Platform Support:**
  - Detect macOS / watchOS / visionOS targets in `lickable doctor` and auto-activate the corresponding platform Licks (`macos`, `watchos`, `visionos`).
  - Stable `1.0` JSON/SARIF schemas and `.lickable/env.json` contract.

---

### Milestone 5 — `v1.1.0`: Eval-Based Hill-Climbing Engine ✅ *(Shipped)*
**Goal:** Establish a rigorous, anti-overfitting 4-tier evaluation and hill-climbing loop to continuously improve Lickable's AST rules, contrast engine, always-on guardrails, and craft playbooks.

- **Swift CLI Deterministic Eval Engine (`LickableEval` + `lickable eval`):**
  - `lickable eval tier1|corpus|score|hygiene` measuring AST rule Precision/Recall/Macro-F1 across all 65 rules, Clean-App FPR, Asset Catalog contrast accuracy, deterministic 0–100 App Craft Scores (with before/after deltas), and `SKILL.md`/`AGENTS.md` progressive-disclosure budgets.
- **Train & Frozen Holdout Corpus (`evals/corpus/`):**
  - 17 labeled AST & contrast cases (covering all 9 Licks + adversarial canonical negatives) plus 4 compilable Xcode SwiftUI benchmark apps (`FieldNotesApp`, `PulsePayApp`, `StageDeckApp`, frozen holdout `ChronicleApp`) and 7 E2E agent tasks.
- **LLM-as-a-Judge, Live Simulator/AX & Autonomous Climber (`evals/rubrics/`, `evals/runner/`):**
  - Multi-trial 7-pillar HIG, Critique Quality, and randomized-position blind pairwise A/B rubrics; FlowDeck/simctl live Screenshot + VoiceOver AX verifier integrated with `lickable compare`; and `hill_climb.py` with immutable-harness enforcement, git keep/revert commits, `ledger.tsv`, periodic holdout gates, and single-file HTML trajectory dashboards.

---

### Milestone 6 — `v1.2.0`: Design Souls (Standards, Blends & Custom Originals) ✅ *(Shipped)*
**Goal:** Pair Lickable's deterministic rule packs (**Licks**) with intentional aesthetic philosophy (**Soul**) — giving every SwiftUI app an unmistakable Layer B identity without ever violating Layer A (the Cupertino Craft Floor).

- **12 Built-In Designer Standards (`skills/lickable/souls/*.md`):**
  - **Jony Ive** (Apple, LoveFrom), **Dieter Rams** (Braun, Vitsœ), **Ludwig Mies van der Rohe** (Bauhaus, IIT), **Matias Duarte** (Danger, Palm, Google), **Susan Kare** (Apple Macintosh, NeXT), **Massimo Vignelli** (Unimark, Vignelli Associates), **Kenya Hara** (MUJI, Nippon Design Center), **Jesper Kouthoofd** (Teenage Engineering), **Edward Tufte** (Yale, Graphics Press), **Bill Atkinson** (Apple), **Charles & Ray Eames** (Herman Miller, Vitra), and **Don Norman** (Apple Fellow, Nielsen Norman Group).
  - Each profile documents companies & iconic works, 5 normalized design axes, SwiftUI defaults, pass-specific guidance, Signature Moment archetypes, Anti-Caricature Guardrails, and a 3-question Critique Lens.
- **Custom Originals & Blends (`references/soul.md` + `BRAND.md`):**
  - Users can apply any Standard, blend two influences with explicit layer ownership (`soul_blend:`), or compose/extract reusable **Originals** in `.lickable/souls/` (team-shared) or `~/.config/lickable/souls/` (personal global house style).
- **Swift CLI & Playbook Integration (`lickable soul` + `LickableCore`):**
  - Added `SoulCatalog` with Project > Global > Standard > Embedded precedence, nested YAML map support in `FrontmatterParser`, `BRAND.md` `soul` / `soul_blend` parsing & safe upsert, `lickable context` Soul reporting, and `lickable soul list|show|use|blend|compose|validate`.
  - Wired progressive-disclosure Soul hooks across `init`, `shape`, `palette`, `typeset`, `feel`, `delight`, `distill`, `clarify`, `document`, `critique`, `compare`, and `live`.

---

## Summary of Immediate Next Actions (Start of M1)

1. Generalize `rules/AGENTS.md`, `SKILL.md`, and existing playbooks to remove PageOne over-fitting, gate iOS 26+ & iPhone Duo cleanly, and add the 3-tier Apple HIG / Xcode `.md` routing section.
2. Scaffold `cli/Package.swift` with the modular `LickableDiscovery` (`ToolProbe` + `DiscoveryRegistry` + per-tool probes) and `LickableRules` (`LickableRule` + composable `Lick` rule packs + single-pass `swift-syntax` `RuleEngine` + 1-file-per-rule modules & fixtures).
3. Replace `skills/lickable/scripts/swiftui-audit-scan.sh` with the self-bootstrapping `skills/lickable/scripts/lickable` shim and wire `.lickable/env.json` into `init.md`.
