# Lickable

> *"We made the buttons on the screen look so good you'll want to lick them."* — Steve Jobs, Macworld 2000

**Lickable `v1.0.0`** is a cross-cutting, Apple-native design, AST audit, WCAG contrast, visual comparison, and craft toolkit — a modular **Agent Skill + Antigravity Plugin + SwiftSyntax CLI** for native SwiftUI apps across **iOS, iPadOS, opt-in iPhone Duo, macOS, watchOS, and visionOS**.

- **Deployment-Target Aware Floor:** Base native craft rules apply from **iOS 17/18+** upward. **Liquid Glass** rules auto-enable on **iOS 26+**, **iPhone Duo** rules activate when opted in via `PRODUCT.md`, and **macOS / watchOS / visionOS** platform Licks auto-enable when detected in `.xcodeproj`, `Package.swift`, or `PRODUCT.md`.
- **Swift-Native CLI (`cli/`):** Single-pass `swift-syntax` AST engine (**65 rules across 9 composable Licks**), Asset Catalog WCAG 2.1 contrast engine, CoreGraphics/CoreText A/B contact sheet compositor + single-file HTML gallery, concurrent modular tool discovery (`lickable doctor`), SARIF 2.1.0 output, and multi-harness installer (`lickable install`).
- **Licks & Soul:** **65 deterministic AST/contrast rules across 9 composable Licks** enforce Layer A (the Cupertino Craft Floor), while **12 built-in Designer Souls (Standards)** — Jony Ive, Dieter Rams, Mies van der Rohe, Matias Duarte, Susan Kare, Massimo Vignelli, Kenya Hara, Jesper Kouthoofd, Edward Tufte, Bill Atkinson, Charles & Ray Eames, and Don Norman — plus **blends** and custom **Originals** shape Layer B (authored identity).
- **Roadmap:** See [ROADMAP.md](./ROADMAP.md) (M1–M6 complete!).

---

## Core Philosophy: The Cupertino Craft Floor

1. **Native Floor, Authored Identity:** Apple HIG and native SwiftUI controls govern navigation, lists, forms, sheets, and semantic surfaces. Brand personality lives where Apple leaves space: accent color, typography voice, iconography/app icon craft, tactile haptics & spring physics, empty states, and 1–2 intentional Signature Moments (`BRAND.md`).
2. **Restraint Penalty:** Actively *penalizes* invented chrome (inline `"Tip: … Got it"` list footers, persistent `Offline` toolbar badges on `offline-first` screens, colliding floating keyboard `"Done"` pills, pinned bottom save bars inside sheets). Apple's flagship apps (**Books, Notes, Mail, Reminders, Music**) are the canonical bar.
3. **Authoritative Apple Resource Cascade:** Resolves API & HIG truth directly from local **Xcode `AdditionalDocumentation/*.md`** and installed Apple skills → Apple's **`.md` HIG/API endpoints** → optional **Sosumi** (`sosumi` CLI/MCP/skill).
4. **Native Verification & Phased Polish:** Verify live on Apple Simulators across Light, Dark, Elevated Dark, Accessibility Dynamic Type (AX2/AX3), and live VoiceOver AX trees. Fix one screen or flow at a time; use native CoreGraphics A/B comparisons (`compare`) or live `#if DEBUG` variant switching (`live`) for genuine aesthetic tradeoffs.

---

## Installation

### Multi-Harness CLI Installer (Recommended)
Auto-detects installed coding agent harnesses (**Antigravity**, **Claude Code**, **Cursor**, **Codex**, **OpenCode**) and wires skills, rules, and plugin links cleanly:

```bash
./skills/lickable/scripts/lickable install
# Preview first without touching disk:
./skills/lickable/scripts/lickable install --dry-run
```

### Universal Agent Skill (`npx skills add`)
```bash
npx skills add peterfriese/Lickable
```

### Homebrew / Source Build
```bash
# Homebrew (once published to tap)
brew install peterfriese/tap/lickable

# Build from source (Swift 6 / macOS 14+)
swift build --package-path cli -c release
```

---

## Swift CLI Subcommands (`cli/`)

| Command | Purpose |
| :--- | :--- |
| `lickable detect [path]` | Single-pass `swift-syntax` AST + Asset Catalog scanner (**65 rules across 9 composable Licks**). Supports `--format markdown\|json\|sarif`, `--severity`, `--strict`, `--ios-version`, `--licks`, `--include-tests`, `--include-previews`, `--self-test`. |
| `lickable contrast [path]` | Parses `Assets.xcassets/**/*.colorset/Contents.json` and computes WCAG 2.1 AA/AAA ratios across Light, Dark, Elevated Dark, and High Contrast against Apple semantic grounds (`--format markdown\|json`, `--min-ratio`, `--strict`). |
| `lickable licks [path]` | Lists all 9 composable **Licks** (`core-ios`, `liquid-glass`, `iphone-duo`, `accessibility`, `restraint`, `asset-contrast`, `macos`, `watchos`, `visionos`), active status, and included rules. |
| `lickable soul [list\|show\|use\|blend\|compose\|validate]` | Browse **12 built-in designer Standards** and custom **Originals**, inspect full SwiftUI defaults & anti-caricature guardrails, apply or blend Souls in `BRAND.md`, scaffold custom project/global Originals, and validate Soul files. |
| `lickable doctor [path]` | Runs 10 concurrent modular `ToolProbe`s (Xcode, `AdditionalDocumentation`, iOS/watchOS/visionOS Simulators, FlowDeck, RocketSim, PhoneRig MCP, Xcode MCP, Sosumi, cooperating Apple skills, Swift linters + custom `.lickable/probes.json`). Supports `--json` and `--write-env`. |
| `lickable ignores [list\|add\|verify\|prune]` | Manages structured suppressions in `.lickable/ignores.json` with required rationale and optional `BRAND.md` Signature Moment link, plus AST-backed stale-ignore pruning. |
| `lickable context [path]` | Emits a token-efficient project + adapter summary (`PRODUCT.md` + `BRAND.md` frontmatter + platforms + active Licks + available tools) for AI coding sessions. |
| `lickable compare` | Native CoreGraphics/CoreText/ImageIO compositor: stitches paired Variant A / B PNGs into labeled contact sheets + a single-file interactive HTML review gallery (Side-by-Side, Wipe Slider, Spacebar Flip, 7-Pillar Checklist) + Markdown summary. |
| `lickable eval` | Deterministic evaluation engine (`tier1`, `corpus`, `score`, `hygiene`) powering Lickable's 4-tier eval & hill-climbing suite (`evals/`). |
| `lickable install` / `update` | Auto-detects and installs/updates Lickable across Antigravity, Claude Code, Cursor, Codex, and OpenCode. |

---

## Full Playbook Vocabulary (23 Playbooks + 12 Designer Souls + 3 Platform Overlays)

| Lifecycle | Commands |
| :--- | :--- |
| **Setup** | `init`, `soul`, `document`, `doctor`, `licks`, `ignores`, `context` |
| **Plan** | `shape` |
| **Review** | `audit`, `critique` |
| **Refine** | `distill`, `clarify`, `onboard`, `extract`, `palette`, `typeset`, `glass`, `adapt`, `feel`, `delight`, `optimize`, `polish`, `harden`, `surfaces` |
| **Verify** | `compare`, `live`, `install`, `update` |
| **Platform Overlays** | `platforms/macos.md`, `platforms/watchos.md`, `platforms/visionos.md` |

---

## Repository Structure

```text
Lickable/
├── plugin.json
├── README.md
├── CHARTER.md
├── ROADMAP.md
├── Formula/
│   └── lickable.rb
├── .github/workflows/
│   └── release.yml
├── assets/
│   ├── logo.png
│   └── licks/
├── rules/
│   └── AGENTS.md
├── cli/
│   ├── Package.swift
│   ├── Sources/
│   │   ├── LickableCore/         # ProjectInspector, YAML frontmatter, config, ignores, env cache, HarnessInstaller
│   │   ├── LickableDiscovery/    # ToolProbe, DiscoveryRegistry, 10 per-tool Probes/
│   │   ├── LickableRules/        # LickableRule, 9 Licks, RuleEngine, 63 AST rules, AssetContrastEngine, SARIFRenderer
│   │   ├── LickableMedia/        # CoreGraphics/CoreText ContactSheetCompositor & ReviewGalleryGenerator
│   │   ├── LickableEval/         # Deterministic CorpusEvaluator, AppCraftScorer, SkillHygieneEvaluator, Tier1Evaluator
│   │   └── LickableCLI/          # detect, contrast, licks, doctor, ignores, context, compare, eval, install, update
│   └── Tests/
│       ├── LickableCoreTests/
│       ├── LickableDiscoveryTests/
│       ├── LickableRulesTests/
│       ├── LickableMediaTests/
│       └── LickableEvalTests/
├── evals/                        # 4-tier eval corpus (train/holdout), LLM rubrics, Simulator/AX verifier & hill-climber
└── skills/
    └── lickable/
        ├── SKILL.md
        ├── references/           # 23 lifecycle playbooks + platforms/{macos,watchos,visionos}.md
        ├── souls/                # 12 built-in Designer Standard Souls (Ive, Rams, Mies, Duarte, …)
        └── scripts/
            └── lickable          # Self-bootstrapping universal macOS shim
```

## License

Apache 2.0 — see [LICENSE](./LICENSE).
