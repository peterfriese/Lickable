<p>
  <img src="./assets/logo.png" alt="Lickable logo" width="64" />
</p>

# Lickable

> *"We made the buttons on the screen look so good you'll want to lick them."* — Steve Jobs, Macworld 2000

The Apple-native craft bar for SwiftUI apps built with AI agents. Inside your coding agent, Lickable strips AI slop, enforces Apple HIG restraint, verifies every screen live on the Simulator, and checks SwiftUI code and Asset Catalog contrast locally.

From your project root:

```bash
npx skills add peterfriese/Lickable
```

Installs the skill for your coding tool — no account, no API key, no telemetry. Your coding agent runs the bundled Swift CLI shim automatically on macOS.

Reload your coding tool, then ask your agent to run `lickable init` (or `/lickable init` where slash commands are supported).

Works with **Antigravity**, **Claude Code**, **Cursor**, **Codex**, **OpenCode**, and any Agent Skills host. Targets **iOS 17/18+**, **iOS 26+ Liquid Glass**, **iPadOS**, **macOS**, **watchOS**, and **visionOS**.

![TapeNote Library Home — Sloppy Baseline vs. Unassisted Redesign vs. With Lickable](./showcase/tapenote/media/three-way-home-light.png)

Same model (**Gemini Neon High**), same frozen vibe-coded SwiftUI field recorder, same locked test suite. **Left:** the sloppy baseline — purple hero banner, `"Pro Tip [Got it]"` card, rainbow tags, colliding FAB. **Center:** asking the exact same model to *"make it Jony Ive"* without Lickable — cleaner, but still weighted down by an inline search rail, hashtag noise, and a truncated bottom dock. **Right:** Lickable's makeover — quiet first-party iOS hierarchy, full-width titles in a Liquid Glass dock, and a single vermilion playhead — chosen **14–0 unanimously** by a blind Claude Opus 5.5 + Gemini Neon panel.

See all 4 controlled case studies — **TapeNote**, **RoastLog**, **Spindle**, and **TripLedger** — in [showcase/README.md](./showcase/README.md).

## Why Lickable

Hardcoded hex grounds with `.scrollContentBackground(.hidden)`. Custom `ScrollView` card stacks where `List(.insetGrouped)` belongs. Inline `"Pro Tip: … Got it"` list footers, persistent `Offline` banners on offline-first apps, pinned bottom save bars inside sheets, and `14pt` buttons that implode at Accessibility Dynamic Type. Ask a coding agent — or even a web-first design skill — for a SwiftUI screen and these patterns show up again and again.

- **Cupertino Craft Floor & Restraint.** Native SwiftUI controls and Apple's Human Interface Guidelines govern navigation, lists, forms, sheets, and semantic surfaces. Lickable actively *penalizes* invented chrome — using Apple's flagship apps (Books, Notes, Mail, Reminders, Music) as the bar.
- **Words for every pass.** *"Make it feel more Apple"* leaves your agent guessing. Asking for `distill`, `glass`, `typeset`, `feel`, or `harden` loads a focused playbook for that single move and points it at one screen.
- **A deterministic SwiftSyntax & WCAG detector.** 65 AST and Asset Catalog contrast rules across 9 composable **Licks** catch structural, accessibility, Liquid Glass, and restraint issues locally. No LLM, no API key.
- **Live Simulator proof.** Verify changes across Light, Dark, Elevated Dark, Dynamic Type AX3, and live VoiceOver trees — and settle real aesthetic tradeoffs with native CoreGraphics A/B contact sheets and blind Pepsi-Challenge HTML galleries.

Lickable works both when rescuing an existing SwiftUI app and when shaping a new one from scratch. To start, point it at a single screen:

```text
Run a Lickable critique on the home screen
```

## How it works

Ask your agent to run `lickable init` once per project. It inspects your `.xcodeproj` / `Package.swift`, asks only what it can't infer (audience, offline posture, deployment targets, visual voice), and writes `PRODUCT.md` and `BRAND.md`. Every later pass reads those contracts. For an existing app, run `document` to capture your current tokens and patterns into `BRAND.md`.

Then name a pass and a narrow target:

```text
Run a Lickable critique on the library screen
Run Lickable distill on the settings sheet
Run Lickable glass on the mini player
Run Lickable harden on the recording editor
```

Narrow targets get dramatically better results: remediating one screen or flow at a time and re-verifying on the Simulator beats batch-editing 30 views at once.

### 23 Playbooks + 3 Platform Overlays

| | Commands |
|---|---|
| **Setup** | `init` writes `PRODUCT.md`, `BRAND.md`, and `.lickable/env.json` · `soul` adopts, blends, or composes a Designer Soul · `document` captures existing tokens into `BRAND.md` · `doctor` probes Xcode docs, Simulators, and Apple tools · `licks`, `ignores`, `context` inspect rules, suppressions, and project summary |
| **Plan** | `shape` designs SwiftUI navigation, modality, and state architecture before writing views |
| **Review** | `audit` runs SwiftSyntax AST + WCAG contrast + live Simulator accessibility checks · `critique` scores a screen across 7 Apple HIG pillars with a Restraint Penalty |
| **Simplify & Copy** | `distill` deletes redundant chrome and quiets noisy screens · `clarify` tightens Apple HIG microcopy and VoiceOver labels · `onboard` designs value-first launch, `TipKit`, and empty states · `extract` lifts repeated styles into `.colorset`, `ButtonStyle`, and `@Entry` |
| **Visual & Motion** | `palette` tunes semantic grounds and WCAG AA/AAA contrast · `typeset` fixes Dynamic Type, `.fontDesign`, and SF Symbol harmony · `glass` applies iOS 26+ Liquid Glass layer separation · `adapt` makes layouts resize cleanly across iPad and foldable scenes · `feel` refines spring physics, haptics, and Reduce Motion · `delight` crafts 1–2 budgeted Signature Moments |
| **Ship** | `optimize` targets 120fps ProMotion smoothness · `polish` runs a surgical pre-ship finish on one flow · `harden` locks down dismiss guards, Undo, keyboard, and VoiceOver · `surfaces` extends craft to Widgets, Live Activities, and Control Center |
| **Verify** | `compare` renders native CoreGraphics A/B contact sheets and interactive wipe/flip HTML galleries · `live` mounts a temporary `#if DEBUG` in-app variant switcher with clean teardown |
| **Platforms** | Auto-activated overlays for **macOS**, **watchOS**, and **visionOS** (`skills/lickable/references/platforms/`) |

## Licks & Soul

Native doesn't mean generic. Lickable separates the non-negotiable Apple floor from authored brand identity:

- **Layer A — 9 Composable Licks (65 deterministic rules):** `core-ios`, `liquid-glass`, `iphone-duo`, `accessibility`, `restraint`, `asset-contrast`, `macos`, `watchos`, and `visionos`. Licks activate automatically based on your deployment target and `PRODUCT.md`.
- **Layer B — 12 Designer Souls (Standards, Blends & Originals):** Shape accent palette, typography voice, density, motion cadence, and 1–2 Signature Moments in `BRAND.md` using built-in Standards (**Jony Ive**, **Dieter Rams**, **Mies van der Rohe**, **Matias Duarte**, **Susan Kare**, **Massimo Vignelli**, **Kenya Hara**, **Jesper Kouthoofd**, **Edward Tufte**, **Bill Atkinson**, **Charles & Ray Eames**, **Don Norman**) — each with anti-caricature guardrails — or blend two and save custom project **Originals** in `.lickable/souls/`.

Ask your agent to apply or blend a Soul directly:

```text
Apply the Dieter Rams Soul to this app
Blend Dieter Rams (75%) with Susan Kare (25%) for iconography and empty-state warmth
```

Or run the same commands directly with the standalone CLI (`brew install peterfriese/tap/lickable`):

```bash
lickable soul list
lickable soul use dieter-rams
lickable soul blend dieter-rams:75 susan-kare:25 --role "iconography & empty-state warmth"
```

## Before & After Showcase

We ran controlled experiments with the exact same model (**Gemini Neon High**) across **3 greenfield apps** (Without vs. With Lickable) and **1 brownfield sloppy-to-marvel makeover** (Sloppy Baseline vs. Unassisted *"Make it Jony Ive"* vs. With Lickable). All 9 Xcode projects compile cleanly, launch on the iOS Simulator, and live in [`showcase/`](./showcase/README.md):

| App | Without Lickable | With Lickable | Case Study |
|---|---|---|---|
| **[TapeNote](./showcase/tapenote/README.md)** *(Brownfield Field Recorder)* | Unassisted: 73 findings · Craft **49/100** · Live touch-target AX **0/100** · Blind panel **0 / 14** | **0 findings** · Craft **100/100** · Live touch-target AX **100/100** · **11/11 locked tests** · Blind panel **14 / 14** | [Filmstrip, Blind Gallery & Code](./showcase/tapenote/README.md) |
| **[RoastLog](./showcase/roastlog/README.md)** *(Coffee Journal & Timer)* | 23 findings · Craft **81/100** · Live touch-target AX **44/100** · 2,593 Swift lines | **0 findings** · Craft **100/100** · Live touch-target AX **80/100** · **2,224 lines (−14%)** | [Walkthrough GIF & Gallery](./showcase/roastlog/README.md) |
| **[Spindle](./showcase/spindle/README.md)** *(Vinyl Library & Queue)* | 66 findings · Craft **49/100** · Live touch-target AX **56/100** · 2,977 Swift lines | **0 findings** · Craft **100/100** · Live touch-target AX **69/100** · **2,227 lines (−25%)** | [Walkthrough GIF & Gallery](./showcase/spindle/README.md) |
| **[TripLedger](./showcase/tripledger/README.md)** *(Group Expense Splitter)* | 27 findings · Craft **75/100** · Live touch-target AX **25/100** · 2,714 Swift lines | **0 findings** · Craft **100/100** · Live touch-target AX **100/100** · **2,269 lines (−16%)** | [Walkthrough GIF & Gallery](./showcase/tripledger/README.md) |

*Craft = deterministic AST + contrast score (0–100). Live touch-target AX = percentage of interactive VoiceOver elements meeting Apple's `≥44pt` minimum on the live Simulator.*

![TapeNote Dynamic Type AX3 — Sloppy Baseline vs. Unassisted Redesign vs. With Lickable](./showcase/tapenote/media/three-way-ax3.png)

Even when an unassisted redesign looks tidy at default text size, stress-testing at **Dynamic Type AX3** exposes the gap immediately: unassisted dock controls shrink to `13×14pt` and collide on top of each other, while Lickable reflows via `AnyLayout`, prunes secondary dock actions, and keeps every control `≥44pt`. See [showcase/METHODOLOGY.md](./showcase/METHODOLOGY.md) for verbatim prompts, isolation steps, and capture scripts. *(`showcase/` is excluded from the shipped skill and copied plugin installs.)*

## Run the detector everywhere

**In your agent.** The always-on `rules/AGENTS.md` floor guides day-to-day SwiftUI edits, and `audit` runs both static checks and live Simulator verification through the bundled shim.

**In your terminal or CI.** Install the standalone macOS binary once to run `lickable` directly from your shell or CI — no agent and no API key required:

```bash
brew install peterfriese/tap/lickable
```

```bash
lickable detect Sources/                                  # SwiftSyntax AST + Asset Catalog scan
lickable detect --strict Sources/                         # Exit 1 on error-level findings
lickable detect --format sarif Sources/ > lickable.sarif  # SARIF 2.1.0 for GitHub Code Scanning
lickable detect --format json Sources/                    # Machine-readable JSON report
lickable contrast Assets.xcassets --strict                # WCAG 2.1 AA/AAA across Light/Dark/Elevated/High Contrast
lickable licks                                            # Active Licks and all 65 rules for this project
lickable doctor                                           # Probe Xcode docs, Simulators, FlowDeck, RocketSim, Sosumi
lickable compare --a ./before --b ./after --blind         # CoreGraphics contact sheets + Blind Pepsi-Challenge HTML gallery
```

To allow an intentional exception (such as a documented `BRAND.md` Signature Moment), record a structured suppression with a required rationale — and verify or prune it when it goes stale:

```bash
lickable ignores add \
  --rule LK-S01 \
  --file Sources/WaveformStageView.swift \
  --reason "Dark studio acoustic instrument bay" \
  --signature-moment waveform-stage

lickable ignores verify   # Flag stale ignores that no longer match any AST finding
lickable ignores prune    # Remove verified stale entries
```

<details>
<summary><b>GitHub Actions SARIF workflow</b></summary>

Upload Lickable findings directly into GitHub Code Scanning so reviewers see native SwiftUI alerts inline on pull requests:

```yaml
permissions:
  contents: read
  security-events: write

jobs:
  lickable:
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4
      - name: Install Lickable CLI
        run: brew install peterfriese/tap/lickable
      - name: Run SwiftUI AST & contrast scan
        run: lickable detect --format sarif Sources/ > lickable.sarif
      - uses: github/codeql-action/upload-sarif@v3
        with:
          sarif_file: lickable.sarif
          category: lickable
```

Pass `--strict` to fail the job on error-level findings, or run `lickable contrast Assets.xcassets --strict` as a dedicated contrast gate.

</details>

<details>
<summary><b>All Swift CLI subcommands</b></summary>

| Command | Purpose |
|---|---|
| `lickable detect [path]` | Single-pass `swift-syntax` AST + Asset Catalog scanner (65 rules across 9 Licks). Supports `--format markdown\|json\|sarif`, `--severity`, `--strict`, `--ios-version`, `--licks`, `--include-tests`, `--include-previews`, `--self-test`. |
| `lickable contrast [path]` | Parses `Assets.xcassets/**/*.colorset/Contents.json` and computes WCAG 2.1 AA/AAA ratios across Light, Dark, Elevated Dark, and High Contrast against Apple semantic grounds. |
| `lickable licks [path]` | Lists all 9 composable Licks, active status for the project, and included rules. |
| `lickable soul [list\|show\|use\|blend\|compose\|validate]` | Browse 12 built-in Standards and custom Originals, apply or blend Souls in `BRAND.md`, scaffold custom Originals, and validate Soul files. |
| `lickable doctor [path]` | Runs 10 concurrent probes (Xcode, `AdditionalDocumentation`, Simulators, FlowDeck, RocketSim, PhoneRig MCP, Xcode MCP, Sosumi, cooperating Apple skills, Swift linters + custom `.lickable/probes.json`). |
| `lickable ignores [list\|add\|verify\|prune]` | Manages `.lickable/ignores.json` with required rationale and AST-backed stale-ignore pruning. |
| `lickable context [path]` | Emits a token-efficient project + adapter summary (`PRODUCT.md`, `BRAND.md`, platforms, active Licks, available tools). |
| `lickable compare` | Native CoreGraphics/CoreText compositor: stitches paired PNGs into labeled contact sheets + single-file interactive HTML gallery (Side-by-Side, Wipe Slider, Spacebar Flip, 7-Pillar Checklist, optional `--blind` mode). |
| `lickable eval` | Deterministic evaluation engine (`tier1`, `corpus`, `score`, `hygiene`) powering Lickable's 4-tier eval suite (`evals/`). |
| `lickable install` / `update` | Auto-detects and installs/updates Lickable across Antigravity, Claude Code, Cursor, Codex, and OpenCode. |

</details>

## Installation

- **Inside your coding agent:** `npx skills add peterfriese/Lickable` — installs the skill and its self-bootstrapping `scripts/lickable` shim (Node is only used by `npx skills`; the shim resolves `lickable` on `PATH`, caches the SHA-256-verified universal macOS release binary, or builds from a local checkout).
- **Standalone shell & CI binary:** `brew install peterfriese/tap/lickable` — puts `lickable` directly on your `PATH`. Verify with `lickable --version` and `lickable detect --self-test`.

<details>
<summary><b>Multi-harness CLI installer (Antigravity, Claude Code, Cursor, Codex, OpenCode)</b></summary>

From a local clone of this repo, auto-detect installed harnesses and wire skills, rules, and plugin links:

```bash
./skills/lickable/scripts/lickable install --dry-run   # preview without touching disk
./skills/lickable/scripts/lickable install             # symlink by default (--mode copy also supported)
./skills/lickable/scripts/lickable update              # refresh existing installs
```

Pass `--harness antigravity,claude,cursor,codex,opencode` (or `--harness all`) to target specific tools explicitly.

</details>

<details>
<summary><b>Build from source (Swift 6 / macOS 14+)</b></summary>

```bash
swift build --package-path cli -c release
./cli/.build/release/lickable detect --self-test
```

</details>

## Project files and git

Commit your shared design contracts so every teammate and coding session stays aligned:
- `PRODUCT.md` — product intent, target platforms, offline posture
- `BRAND.md` — active Designer Soul, semantic tokens, and 1–2 Signature Moments
- `.lickable/config.json`, `.lickable/ignores.json`, and `.lickable/souls/*.md` (when present)

Keep machine-local tool discovery and visual review captures out of git:

<details>
<summary><b>Copy the <code>.gitignore</code> entries</b></summary>

```gitignore
# Lickable machine-local caches and visual comparison artifacts
.lickable/env.json
.lickable/compare/
```

</details>

## Good to know

**Deployment-target aware.** Base native craft rules apply from iOS 17/18+ upward. **Liquid Glass** rules (`liquid-glass` Lick and the `glass` pass) auto-enable only on **iOS 26+**. **iPhone Duo** checks run only when opted in via `PRODUCT.md`. **macOS**, **watchOS**, and **visionOS** platform Licks and overlays auto-enable when detected in `.xcodeproj`, `Package.swift`, or `PRODUCT.md`.

**Authoritative Apple Resource Cascade.** Rather than relying on stale API memory, Lickable resolves SwiftUI and HIG truth offline first from local Xcode `AdditionalDocumentation/*.md` and installed cooperating Apple skills (`swiftui-specialist`, `swiftui-liquid-glass`, `swiftui-whats-new-27`, `app-resizability`, `app-intents-specialist`, etc.), then Apple's direct `.md` documentation endpoints, and optionally [Sosumi](https://sosumi.ai) when installed.

**Zero telemetry, offline-ready.** Lickable sends no usage telemetry, code, prompts, or project metadata anywhere. If you want to block even the one-time SHA-256-verified binary download in the CLI shim, install via Homebrew or set `LICKABLE_NO_DOWNLOAD=1`.

**Something broken?** Run `lickable doctor` (or ask your agent to run Lickable doctor) to diagnose Xcode docs, Simulators, FlowDeck, RocketSim, PhoneRig, Sosumi, and cooperating skills — and `lickable detect --self-test` to verify the AST engine.

<details>
<summary><b>Repository structure</b></summary>

```text
Lickable/
├── plugin.json                   # Antigravity plugin manifest
├── Formula/lickable.rb           # Homebrew formula
├── assets/                       # Liquid Glass logo & Lick artwork
├── rules/AGENTS.md               # Lean always-on Cupertino Craft Floor guardrails
├── cli/
│   ├── Sources/
│   │   ├── LickableCore/         # ProjectInspector, YAML contracts, Souls, ignores, HarnessInstaller
│   │   ├── LickableDiscovery/    # 10 concurrent ToolProbes (Xcode, Simulators, FlowDeck, RocketSim, …)
│   │   ├── LickableRules/        # 9 Licks, 65 SwiftSyntax AST + Asset Catalog WCAG rules, SARIFRenderer
│   │   ├── LickableMedia/        # Native CoreGraphics/CoreText contact sheet & HTML gallery compositor
│   │   ├── LickableEval/         # Deterministic 4-tier eval & Craft Score engine
│   │   └── LickableCLI/          # CLI subcommands
│   └── Tests/                    # Unit & fixture test suites
├── evals/                        # 4-tier eval corpus, rubrics & hill-climber
├── showcase/                     # 4 controlled Before/After case studies (excluded from shipped skill)
└── skills/lickable/
    ├── SKILL.md                  # Progressive-disclosure router
    ├── references/               # 23 lifecycle playbooks + macOS/watchOS/visionOS overlays
    ├── souls/                    # 12 built-in Designer Standard Souls
    └── scripts/lickable          # Self-bootstrapping universal macOS shim
```

</details>

## Community

- [Issues](https://github.com/peterfriese/Lickable/issues) for bugs, rule ideas, and custom Designer Souls.
- [ROADMAP.md](./ROADMAP.md) for shipped milestones (M1–M6) and upcoming work, and [CHARTER.md](./CHARTER.md) for design principles.

## License

Apache 2.0 — see [LICENSE](./LICENSE).

Inspired by Paul Bakaus's [Impeccable](https://github.com/pbakaus/impeccable), built from the ground up for Apple's Human Interface Guidelines and native SwiftUI.

---

Created by [Peter Friese](https://peterfriese.dev)
