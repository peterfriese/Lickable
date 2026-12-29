<p>
  <img src="./assets/logo.png" alt="Lickable logo" width="64" />
</p>

# Lickable

> "We made the buttons on the screen look so good you'll want to lick them." — Steve Jobs, Macworld 2000

Lickable is a design and audit toolkit for SwiftUI apps built with coding agents. It helps your agent stick to Apple's Human Interface Guidelines, runs a local SwiftSyntax scanner and Asset Catalog contrast checker, and lets you verify every screen on the Simulator.

Install it from your project root:

```bash
npx skills add peterfriese/Lickable
```

Works with Antigravity, Claude Code, Cursor, Codex, OpenCode, and any Agent Skills host. Targets iOS 17/18+, iOS 26+ Liquid Glass, iPadOS, macOS, watchOS, and visionOS.

![TapeNote Library Home framed in iPhone 18 Pro — Sloppy Baseline vs. Unassisted Redesign vs. With Lickable](./showcase/tapenote/media/tapenote-home-framed.png)

All three screens above came from the same model (Gemini Neon High), starting from the same messy SwiftUI field recorder and the same 11 locked unit tests. On the left is the original vibe-coded app, with its purple gradient header, "Pro Tip" banner, rainbow tags, and a record button sitting right on top of the mini-player. In the middle, I asked the same model to "make it Jony Ive" without Lickable; it cleaned up the colors, sure, but left behind an inline search bar, tag clutter, and a truncated bottom dock. On the right is the Lickable version. A blind review panel (Claude Opus 5.5 and Gemini Neon) picked it 14–0.

You can check out all four case studies (TapeNote, RoastLog, Spindle, and TripLedger) in [showcase/README.md](./showcase/README.md).

## Why I built this

When I tried using a web-first design skill on one of my SwiftUI apps, it kept fighting iOS. The agent stripped grouped list backgrounds with `.scrollContentBackground(.hidden)`, swapped `List(.insetGrouped)` for hand-rolled `ScrollView` card stacks, added inline `"Pro Tip"` cards nobody asked for, put a permanent `Offline` badge on an offline-first app, and pinned save buttons to the bottom of sheets. On top of that, custom `14pt` buttons completely fell apart the moment I turned on larger Dynamic Type sizes.

I still wanted the good parts of a structured design workflow: clear brand direction, contrast checks, Dynamic Type testing, and live visual review. I just wanted it built for Apple platforms from day one.

Here is what Lickable gives your agent:

- **Native iOS first.** Navigation, lists, forms, sheets, and semantic colors stay canonical SwiftUI. Your app's personality goes into accent color, typography, icons, haptics, empty states, and one or two real signature moments. Unnecessary chrome gets flagged against Apple's own apps (Books, Notes, Mail, Reminders, Music).
- **Clear commands instead of vague prompts.** Asking an agent to "make this look more Apple" is hit-or-miss. Asking for `distill`, `glass`, `typeset`, `feel`, or `harden` loads a short guide written for that exact pass on a single screen.
- **Fast local static analysis.** 65 SwiftSyntax AST and Asset Catalog WCAG contrast rules (grouped into 9 Licks) catch layout, accessibility, Liquid Glass, and clutter issues right on your Mac, with no LLM calls.
- **Live Simulator checks.** Inspect screens across Light, Dark, Elevated Dark, Dynamic Type AX3, and VoiceOver, and compare variants side by side using native contact sheets and HTML wipe galleries.

You can use Lickable on an existing codebase or when starting a new app. The quickest way to try it is on one screen:

```text
Run a Lickable critique on the home screen
```

## How it works

Reload your coding tool after installing, then ask your agent to run `lickable init` (or `/lickable init` if your tool supports slash commands). It inspects your `.xcodeproj` or `Package.swift`, asks only for the things it can't infer (audience, offline behavior, target platforms, visual direction), and writes `PRODUCT.md` and `BRAND.md`. Every pass after that reads those two files. If you already have an app with an established look, run `document` to capture your current styles into `BRAND.md`.

Then point a pass at a specific screen:

```text
Run a Lickable critique on the library screen
Run Lickable distill on the settings sheet
Run Lickable glass on the mini player
Run Lickable harden on the recording editor
```

Working on one screen or flow at a time gets much better results than letting an agent touch 30 views in one shot.

### Playbooks

Lickable ships 23 focused passes plus platform overlays for macOS, watchOS, and visionOS:

| | Commands |
|---|---|
| **Setup** | `init` creates `PRODUCT.md`, `BRAND.md`, and `.lickable/env.json` · `soul` picks, blends, or creates a Designer Soul · `document` reads your existing tokens into `BRAND.md` · `doctor` checks Xcode docs, Simulators, and local tools · `licks`, `ignores`, `context` inspect rules, suppressions, and project setup |
| **Plan** | `shape` maps out SwiftUI navigation, sheets, and state before writing views |
| **Review** | `audit` runs the AST scanner, contrast checks, and Simulator accessibility audit · `critique` reviews a screen against Apple HIG pillars and flags extra chrome |
| **Simplify & Copy** | `distill` removes redundant UI and quiets busy screens · `clarify` tightens button labels, copy, and VoiceOver text · `onboard` handles first-run flows, `TipKit`, and empty states · `extract` moves repeated styles into `.colorset`, `ButtonStyle`, and `@Entry` |
| **Visual & Motion** | `palette` tunes semantic colors and WCAG AA/AAA contrast · `typeset` fixes Dynamic Type, `.fontDesign`, and SF Symbols · `glass` handles iOS 26+ Liquid Glass layers · `adapt` makes layouts resize cleanly for iPad and multi-window · `feel` tunes springs, haptics, and Reduce Motion · `delight` builds 1–2 intentional signature moments |
| **Ship** | `optimize` fixes 120fps scrolling and redraw issues · `polish` runs a final pass on alignment and state transitions · `harden` adds dismiss guards, Undo, keyboard support, and VoiceOver checks · `surfaces` covers Widgets, Live Activities, and Control Center |
| **Verify** | `compare` builds CoreGraphics A/B contact sheets and an interactive wipe/flip HTML gallery · `live` adds a temporary `#if DEBUG` variant switcher and removes it when you're done |
| **Platforms** | Platform guides for macOS, watchOS, and visionOS (`skills/lickable/references/platforms/`), enabled automatically when those targets exist |

## Licks and Souls

Sticking to Apple's HIG still leaves plenty of room for personality, so Lickable splits its rules into two layers:

- **9 Licks.** 65 deterministic rules covering `core-ios`, `liquid-glass`, `iphone-duo`, `accessibility`, `restraint`, `asset-contrast`, `macos`, `watchos`, and `visionos`. They turn on automatically based on your deployment target and `PRODUCT.md`.
- **12 Designer Souls.** Optional design voices you can declare in `BRAND.md` to guide accent color, typography, density, and motion without breaking native conventions. Built-in Standards include Jony Ive, Dieter Rams, Mies van der Rohe, Matias Duarte, Susan Kare, Massimo Vignelli, Kenya Hara, Jesper Kouthoofd, Edward Tufte, Bill Atkinson, Charles & Ray Eames, and Don Norman. You can pick one, blend two together, or write your own in `.lickable/souls/`.

Ask your agent directly:

```text
Apply the Dieter Rams Soul to this app
Blend Dieter Rams (75%) with Susan Kare (25%) for iconography and empty-state warmth
```

Or run the same commands with the standalone CLI (`brew install peterfriese/tap/lickable`):

```bash
lickable soul list
lickable soul use dieter-rams
lickable soul blend dieter-rams:75 susan-kare:25 --role "iconography & empty-state warmth"
```

## Before and after

To see what difference Lickable actually makes, I ran the same model (Gemini Neon High) on three greenfield apps (with and without Lickable) and one brownfield makeover (sloppy baseline vs. unassisted "make it Jony Ive" vs. Lickable). All nine Xcode projects compile, run on the iOS Simulator, and live in [`showcase/`](./showcase/README.md):

| App | Without Lickable | With Lickable | Case Study |
|---|---|---|---|
| **[TapeNote](./showcase/tapenote/README.md)** *(Field Recorder, makeover)* | Unassisted: 73 findings · Craft 49/100 · Touch-target AX 0/100 · Blind panel 0/14 | 0 findings · Craft 100/100 · Touch-target AX 100/100 · 11/11 locked tests · Blind panel 14/14 | [Filmstrip, Blind Gallery & Code](./showcase/tapenote/README.md) |
| **[RoastLog](./showcase/roastlog/README.md)** *(Coffee Journal & Timer)* | 23 findings · Craft 81/100 · Touch-target AX 44/100 · 2,593 Swift lines | 0 findings · Craft 100/100 · Touch-target AX 80/100 · 2,224 lines (−14%) | [Walkthrough GIF & Gallery](./showcase/roastlog/README.md) |
| **[Spindle](./showcase/spindle/README.md)** *(Vinyl Library & Queue)* | 66 findings · Craft 49/100 · Touch-target AX 56/100 · 2,977 Swift lines | 0 findings · Craft 100/100 · Touch-target AX 69/100 · 2,227 lines (−25%) | [Walkthrough GIF & Gallery](./showcase/spindle/README.md) |
| **[TripLedger](./showcase/tripledger/README.md)** *(Group Expense Splitter)* | 27 findings · Craft 75/100 · Touch-target AX 25/100 · 2,714 Swift lines | 0 findings · Craft 100/100 · Touch-target AX 100/100 · 2,269 lines (−16%) | [Walkthrough GIF & Gallery](./showcase/tripledger/README.md) |

*Craft = deterministic AST + contrast score (0–100). Touch-target AX = share of live VoiceOver controls on the Simulator meeting Apple's `≥44pt` minimum.*

![TapeNote Dynamic Type AX3 framed in iPhone 18 Pro — Sloppy Baseline vs. Unassisted Redesign vs. With Lickable](./showcase/tapenote/media/tapenote-ax3-framed.png)

Dynamic Type AX3 is where unassisted AI screens usually fall apart. In the middle screen above, the playback controls shrink down to `13×14pt` and overlap each other. On the right, the Lickable version reflows vertically with `AnyLayout`, hides secondary skip buttons at accessibility sizes, and keeps every tap target at least `44pt`. You can read the exact prompts, isolation setup, and capture scripts in [showcase/METHODOLOGY.md](./showcase/METHODOLOGY.md). (`showcase/` is excluded when installing the skill or copying the plugin.)

## Running the scanner locally and in CI

Inside your coding agent, `rules/AGENTS.md` keeps everyday edits clean and `audit` runs the bundled CLI shim automatically.

If you also want to run `lickable` from your own terminal or in CI, install the standalone macOS binary via Homebrew:

```bash
brew install peterfriese/tap/lickable
```

```bash
lickable detect Sources/                                  # SwiftSyntax AST + Asset Catalog scan
lickable detect --strict Sources/                         # Exit 1 on error-level findings
lickable detect --format sarif Sources/ > lickable.sarif  # SARIF 2.1.0 for GitHub Code Scanning
lickable detect --format json Sources/                    # Machine-readable JSON report
lickable contrast Assets.xcassets --strict                # WCAG 2.1 AA/AAA across Light, Dark, Elevated, High Contrast
lickable licks                                            # Active Licks and all 65 rules for this project
lickable doctor                                           # Check Xcode docs, Simulators, FlowDeck, RocketSim, Sosumi
lickable compare --a ./before --b ./after --blind         # CoreGraphics contact sheets + Blind Pepsi-Challenge HTML gallery
```

When a rule flags something you did on purpose (such as a signature moment in `BRAND.md`), add an ignore entry with a short reason. Later you can check for stale ignores and prune them:

```bash
lickable ignores add \
  --rule LK-S01 \
  --file Sources/WaveformStageView.swift \
  --reason "Dark studio acoustic instrument bay" \
  --signature-moment waveform-stage

lickable ignores verify   # Find ignores that no longer match anything
lickable ignores prune    # Remove stale entries
```

<details>
<summary><b>GitHub Actions SARIF workflow</b></summary>

Upload findings to GitHub Code Scanning so SwiftUI issues appear inline on pull requests:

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

Add `--strict` if you want error-level findings to fail the build, or run `lickable contrast Assets.xcassets --strict` as a separate contrast check.

</details>

<details>
<summary><b>All Swift CLI subcommands</b></summary>

| Command | Purpose |
|---|---|
| `lickable detect [path]` | SwiftSyntax AST + Asset Catalog scanner (65 rules across 9 Licks). Supports `--format markdown\|json\|sarif`, `--severity`, `--strict`, `--ios-version`, `--licks`, `--include-tests`, `--include-previews`, `--self-test`. |
| `lickable contrast [path]` | Parses `Assets.xcassets/**/*.colorset/Contents.json` and checks WCAG 2.1 AA/AAA ratios across Light, Dark, Elevated Dark, and High Contrast against Apple semantic backgrounds. |
| `lickable licks [path]` | Lists all 9 Licks, which ones are active for the project, and their rules. |
| `lickable soul [list\|show\|use\|blend\|compose\|validate]` | Browse 12 built-in Standards and custom Originals, apply or blend Souls in `BRAND.md`, scaffold custom Originals, and validate Soul files. |
| `lickable doctor [path]` | Checks Xcode, `AdditionalDocumentation`, Simulators, FlowDeck, RocketSim, PhoneRig MCP, Xcode MCP, Sosumi, cooperating Apple skills, Swift linters, and custom `.lickable/probes.json`. |
| `lickable ignores [list\|add\|verify\|prune]` | Manages `.lickable/ignores.json` with required reasons and stale-ignore pruning. |
| `lickable context [path]` | Prints a compact project and tool summary (`PRODUCT.md`, `BRAND.md`, platforms, active Licks, detected tools). |
| `lickable compare` | Stitches paired PNGs into CoreGraphics contact sheets plus a single-file HTML review gallery (Side-by-Side, Wipe Slider, Spacebar Flip, 7-Pillar Checklist, optional `--blind` mode). |
| `lickable eval` | Runs Lickable's deterministic evaluation suite (`tier1`, `corpus`, `score`, `hygiene`) against `evals/`. |
| `lickable install` / `update` | Installs or updates Lickable across Antigravity, Claude Code, Cursor, Codex, and OpenCode. |

</details>

## Installation

- **For your coding agent:** `npx skills add peterfriese/Lickable` installs the skill and its `scripts/lickable` shim. Node is only needed for `npx skills`; at runtime the shim picks up `lickable` from `PATH`, downloads and caches the SHA-256-verified macOS release binary, or builds from a local checkout.
- **For your shell and CI:** `brew install peterfriese/tap/lickable` puts `lickable` on your `PATH`. Run `lickable --version` and `lickable detect --self-test` to verify.

<details>
<summary><b>Multi-harness CLI installer</b></summary>

From a local clone of this repo, detect installed harnesses (Antigravity, Claude Code, Cursor, Codex, OpenCode) and wire up skills, rules, and plugin links:

```bash
./skills/lickable/scripts/lickable install --dry-run   # preview without touching disk
./skills/lickable/scripts/lickable install             # symlinks by default (--mode copy also supported)
./skills/lickable/scripts/lickable update              # refresh existing installs
```

Pass `--harness antigravity,claude,cursor,codex,opencode` (or `--harness all`) to pick specific tools.

</details>

<details>
<summary><b>Build from source</b></summary>

Requires Swift 6 on macOS 14+:

```bash
swift build --package-path cli -c release
./cli/.build/release/lickable detect --self-test
```

</details>

## Project files and git

Commit the shared project files so everyone on the team (and every agent session) works from the same baseline:
- `PRODUCT.md` — what the app does, target platforms, and offline behavior
- `BRAND.md` — active Designer Soul, color tokens, and 1–2 signature moments
- `.lickable/config.json`, `.lickable/ignores.json`, and `.lickable/souls/*.md` (if you use them)

Keep machine-local tool detection and comparison screenshots out of git:

<details>
<summary><b>Copy the <code>.gitignore</code> entries</b></summary>

```gitignore
# Lickable machine-local caches and visual comparison artifacts
.lickable/env.json
.lickable/compare/
```

</details>

## Good to know

**Adapts to your deployment target.** Base iOS rules run on iOS 17/18+ and up. Liquid Glass rules (`liquid-glass` and the `glass` pass) only turn on for iOS 26+. iPhone Duo rules stay off unless you opt in via `PRODUCT.md`. macOS, watchOS, and visionOS rules turn on automatically when detected in `.xcodeproj`, `Package.swift`, or `PRODUCT.md`.

**Uses Xcode's own docs first.** Instead of relying on stale model memory, Lickable checks Xcode's bundled `AdditionalDocumentation/*.md` and any installed Apple skills (`swiftui-specialist`, `swiftui-liquid-glass`, `swiftui-whats-new-27`, `app-resizability`, `app-intents-specialist`, etc.) locally first, then Apple's `.md` documentation endpoints, and [Sosumi](https://sosumi.ai) if you have it installed.

**No telemetry, works offline.** Lickable doesn't send analytics, prompts, code, or project metadata anywhere. If you want to block even the one-time release binary download in `scripts/lickable`, install with Homebrew or set `LICKABLE_NO_DOWNLOAD=1`.

**Something not working?** Run `lickable doctor` (or ask your agent to run it) to check Xcode docs, Simulators, FlowDeck, RocketSim, PhoneRig, Sosumi, and installed skills. Run `lickable detect --self-test` to verify the AST scanner.

<details>
<summary><b>Repository structure</b></summary>

```text
Lickable/
├── plugin.json                   # Antigravity plugin manifest
├── Formula/lickable.rb           # Homebrew formula
├── assets/                       # Logo and Lick icons
├── rules/AGENTS.md               # Always-on SwiftUI craft guardrails
├── cli/
│   ├── Sources/
│   │   ├── LickableCore/         # Project inspection, YAML contracts, Souls, ignores, installer
│   │   ├── LickableDiscovery/    # 10 tool probes (Xcode, Simulators, FlowDeck, RocketSim, ...)
│   │   ├── LickableRules/        # 9 Licks, 65 SwiftSyntax AST + contrast rules, SARIF output
│   │   ├── LickableMedia/        # CoreGraphics contact sheet and HTML gallery generator
│   │   ├── LickableEval/         # Deterministic eval and Craft Score engine
│   │   └── LickableCLI/          # CLI subcommands
│   └── Tests/                    # Unit and fixture tests
├── evals/                        # 4-tier eval corpus, rubrics, and hill-climber
├── showcase/                     # 4 Before/After case studies (excluded from shipped skill)
└── skills/lickable/
    ├── SKILL.md                  # Progressive-disclosure skill router
    ├── references/               # 23 playbooks + macOS/watchOS/visionOS overlays
    ├── souls/                    # 12 built-in Designer Souls
    └── scripts/lickable          # Self-bootstrapping universal macOS shim
```

</details>

## Community

- [Issues](https://github.com/peterfriese/Lickable/issues) for bugs, rule ideas, and custom Souls.
- [ROADMAP.md](./ROADMAP.md) for shipped milestones (M1–M6) and what's next, plus [CHARTER.md](./CHARTER.md) for the background story.

## License

Apache 2.0. See [LICENSE](./LICENSE).

Inspired by Paul Bakaus's [Impeccable](https://github.com/pbakaus/impeccable), built from scratch for Apple's Human Interface Guidelines and native SwiftUI.

---

Created by [Peter Friese](https://peterfriese.dev)
