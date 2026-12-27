# Lickable

> *"We made the buttons on the screen look so good you'll want to lick them."* — Steve Jobs, Macworld 2000

**Lickable** is a cross-cutting, Apple-native design, AST audit, and craft toolkit — a modular **Agent Skill + Antigravity Plugin + SwiftSyntax CLI** for **native SwiftUI apps**.

- **Deployment-Target Aware Floor:** Base native craft rules apply from **iOS 17/18+** upward. **Liquid Glass** rules auto-enable on **iOS 26+**, and **iPhone Duo** rules activate when opted in via `PRODUCT.md` or detected.
- **Modular Swift CLI (`cli/`):** Single-pass `swift-syntax` AST rule engine with composable rule packs (**Licks**) and concurrent per-tool discovery (`lickable doctor`).
- **Roadmap:** See [ROADMAP.md](./ROADMAP.md) for M1–M4 milestones.

---

## Core Philosophy: The Cupertino Craft Floor

1. **Native Floor, Authored Identity:** Apple HIG and native SwiftUI controls govern navigation, lists, forms, sheets, and semantic surfaces. Brand personality lives where Apple leaves space: accent color, typography voice, iconography/app icon craft, tactile haptics & spring physics, empty states, and 1–2 intentional Signature Moments (`BRAND.md`).
2. **Restraint Penalty:** Actively *penalizes* invented chrome (inline `"Tip: … Got it"` list footers, persistent `Offline` toolbar badges on `offline-first` screens, colliding floating keyboard `"Done"` pills, pinned bottom save bars inside sheets). Apple's flagship apps (**Books, Notes, Mail, Reminders, Music**) are the canonical bar.
3. **Authoritative Apple Resource Cascade:** Resolves API & HIG truth directly from local **Xcode `AdditionalDocumentation/*.md`** and installed Apple skills → Apple's **`.md` HIG/API endpoints** → optional **Sosumi** (`sosumi` CLI/MCP/skill).
4. **Native Verification & Phased Polish:** Verify live on iOS Simulators across Light, Dark, Elevated Dark, Accessibility Dynamic Type (AX2/AX3), and live VoiceOver AX trees (plus iPad Split View or opt-in iPhone Duo). Fix one screen or flow at a time.

---

## Installation

### 1. Universal Agent Skill (`npx skills add`)
Works across Antigravity, Claude Code, Codex, Cursor, OpenCode, and other Agent Skills hosts:

```bash
npx skills add peterfriese/Lickable
```

### 2. Antigravity Plugin (Local Checkout)
Symlink the repository root directly into your Antigravity plugins directory:

```bash
ln -s /path/to/Lickable ~/.gemini/config/plugins/lickable
```

### 3. Swift CLI (`lickable`)
The skill includes a self-bootstrapping shim (`skills/lickable/scripts/lickable`) that finds or builds the Swift CLI automatically. You can also install or build it directly:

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
| `lickable detect [path]` | Single-pass `swift-syntax` AST scanner (39 rules across 5 composable Licks). Supports `--format markdown\|json`, `--severity`, `--strict`, `--ios-version`, `--licks`, `--include-tests`, `--include-previews`, `--self-test`. |
| `lickable licks [path]` | Lists all composable **Licks** (`core-ios`, `liquid-glass`, `iphone-duo`, `accessibility`, `restraint`), which ones are auto-active for the project, and all included rules. |
| `lickable doctor [path]` | Runs 10 concurrent modular `ToolProbe`s (Xcode, `AdditionalDocumentation`, Simulators, FlowDeck, RocketSim, PhoneRig MCP, Xcode MCP, Sosumi, cooperating Apple skills, Swift linters + custom `.lickable/probes.json`). Supports `--json` and `--write-env`. |
| `lickable ignores [list\|add\|verify\|prune]` | Manages structured suppressions in `.lickable/ignores.json` with required rationale and optional `BRAND.md` Signature Moment link, plus stale-ignore pruning. |
| `lickable context [path]` | Emits a token-efficient project + adapter summary (`PRODUCT.md` + `BRAND.md` frontmatter + active Licks + available tools) for AI coding sessions. |

---

## Playbook Commands

Invoke any pass by name (e.g., *"run lickable audit on the Inbox screen"* or *"lickable init"*):

| Command | Reference Playbook | Purpose |
| :--- | :--- | :--- |
| `init` | `references/init.md` | Hybrid tool discovery (`.lickable/env.json`) + scaffold `PRODUCT.md` & `BRAND.md` with YAML frontmatter |
| `audit` | `references/audit.md` | AST static scan (`lickable detect`) + deployment-aware live Simulator matrix & AX tree check |
| `critique` | `references/critique.md` | 7-pillar Apple HIG UX critique with connectivity-aware Restraint Penalty (`LK-01`, …) |
| `polish` | `references/polish.md` | Surgical visual & tactile finish pass (alignment, zero-jump transitions, `.sensoryFeedback`, states) |
| `glass` | `references/glass.md` | iOS 26+ Liquid Glass surfaces, containers, tinting, contrast, and bare symbol hygiene |
| `adapt` | `references/adapt.md` | Continuous resizability (`AnyLayout`, `ViewThatFits`, adaptive grids), iPad Split View, opt-in iPhone Duo |
| `feel` | `references/feel.md` | Fluid spring choreography, interactive gestures, `.contentTransition(.numericText())`, `Reduce Motion` parity |
| `harden` | `references/harden.md` | Connectivity posture, `.interactiveDismissDisabled`, Undo state integrity, keyboard ergonomics, AX/VoiceOver |
| `compare` | `references/compare.md` | Live Simulator A/B visual comparison with paired screenshots and tradeoff review |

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
│   │   ├── LickableCore/         # ProjectInspector, YAML frontmatter, config, ignores, env cache
│   │   ├── LickableDiscovery/    # ToolProbe, DiscoveryRegistry, 10 per-tool Probes/
│   │   ├── LickableRules/        # LickableRule, 5 Licks, RuleEngine, 39 AST rules
│   │   └── LickableCLI/          # detect, licks, doctor, ignores, context
│   └── Tests/
│       ├── LickableCoreTests/
│       ├── LickableDiscoveryTests/
│       └── LickableRulesTests/
└── skills/
    └── lickable/
        ├── SKILL.md
        ├── references/
        └── scripts/
            └── lickable          # Self-bootstrapping universal macOS shim
```

## License

Apache 2.0 — see [LICENSE](./LICENSE).
