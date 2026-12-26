# Lickable

> *"We made the buttons on the screen look so good you'll want to lick them."* — Steve Jobs, Macworld 2000

**Lickable** is a cross-cutting, Apple-native counterpart to `impeccable` — a modular, command-driven design, audit, and polish **Agent Skill + Antigravity Plugin** for **native SwiftUI apps**.

- **v1 Targets:** iOS, iPadOS, and iPhone Duo (iOS 26/27 & Liquid Glass)
- **v2 Roadmap:** Clean platform overlays for macOS, watchOS, and visionOS on top of the shared Cupertino Craft Floor

---

## Why Lickable Exists

Web-first design skills routinely fight native Apple craft. When applied to a real iOS 27 / iPhone Duo SwiftUI app, generic web design-director rubrics introduce hardcoded hex backgrounds + `.scrollContentBackground(.hidden)`, custom Sign in with Apple buttons, `ScrollView` card stacks instead of `Form`/`List(.insetGrouped)`, `GeometryReader` progress bars, colliding floating keyboard `"Done"` pills, and invented chrome like inline `"Tip: … Got it"` list footers or global `Offline` badges on offline-first apps.

**Lickable** keeps what works — deliberate brand identity (`BRAND.md`), Dynamic Type AX stress-testing, WCAG AA contrast verification, VoiceOver tree hygiene, unsaved-form dismiss guards, and Undo integrity — inside a **native-first Apple workflow** with zero web bias.

---

## Cross-Cutting by Design

1. **Cross-Lifecycle:** Lean always-on guardrails (`rules/AGENTS.md`) protect everyday feature coding, while 9 focused commands cover initial identity (`init`), static + live simulator auditing (`audit`), HIG critique (`critique`), targeted refinement (`polish`, `glass`, `adapt`, `feel`, `harden`), and live A/B visual comparison (`compare`).
2. **Cross-Skill Cooperative:** Lickable owns the cross-cutting craft, restraint, layout, accessibility, and live verification layer — and explicitly delegates API specifics to official/specialist Apple skills whenever installed (`swiftui-whats-new-27`, `swiftui-iphone-duo`, `swiftui-liquid-glass`, `swiftui-specialist`, `app-resizability`, `swiftui-pro`, `app-intents-specialist`, `photokit`).
3. **Cross-Harness & Cross-Platform Ready:** Ships in dual format — universal **Agent Skill** (`skills/lickable/SKILL.md`) + **Antigravity Plugin** (`plugin.json`) — with zero host lock-in and pluggable Simulator verification adapters (**FlowDeck**, **RocketSim**, **PhoneRig**, or plain `xcrun simctl`).

---

## Core Philosophy: The Cupertino Craft Floor

1. **Native Floor, Authored Identity:** Apple HIG and native SwiftUI controls govern navigation, lists, forms, sheets, and semantic surfaces. Brand personality lives where Apple leaves space: accent color, typography voice, iconography/app icon craft, tactile haptics & spring physics, empty states, and 1–2 intentional signature moments.
2. **Restraint Penalty:** Lickable's rubric actively *penalizes* invented chrome (inline list tips, global offline banners on offline-first screens, floating keyboard `"Done"` pills, redundant badges). Apple's own iOS 27 apps (Books, Notes, Mail, Reminders, Music) are the canonical bar.
3. **Skill Cooperation:** Never duplicate or contradict installed Apple framework skills.
4. **Native Verification & Phased Polish:** Verify live on compact iPhone and unfolded iPhone Duo simulators across Light, Dark, Elevated Dark, Accessibility Extra Large Dynamic Type, and live VoiceOver AX trees. Fix one screen or flow at a time; use side-by-side simulator A/B comparisons for genuine aesthetic tradeoffs.

---

## Installation

### Universal Agent Skill (`npx skills add`)
Works across Antigravity, Claude Code, Codex, Cursor, OpenCode, and other Agent Skills hosts:

```bash
npx skills add peterfriese/Lickable
```

### Antigravity Plugin (Local Checkout)
Symlink the repository root directly into your Antigravity plugins directory:

```bash
ln -s /path/to/Lickable ~/.gemini/config/plugins/lickable
```

This activates both the `lickable` skill and the lean always-on `rules/AGENTS.md` floor.

---

## Commands

Invoke any pass by name (e.g., *"run lickable audit on the Library screen"* or *"lickable polish"*):

| Command | Reference Playbook | Purpose |
| :--- | :--- | :--- |
| `init` | `references/init.md` | Capture app identity (`PRODUCT.md` + `BRAND.md`), target devices, 1–2 signature moments, and explicit native contracts |
| `audit` | `references/audit.md` | Deterministic static scan (`swiftui-audit-scan.sh`) + live Simulator verification across iPhone & iPhone Duo |
| `critique` | `references/critique.md` | 7-pillar Apple HIG UX critique (Clarity, Deference, Liquid Glass, Direct Manipulation, Adaptivity, Accessibility, Restraint) with keyed findings (`LK-01`, …) |
| `polish` | `references/polish.md` | Surgical visual & tactile finish pass (alignment, zero-jump transitions, `.sensoryFeedback`, press states, image/loading states) |
| `glass` | `references/glass.md` | iOS 26/27 Liquid Glass surfaces, containers, tinting, contrast, and symbol hygiene |
| `adapt` | `references/adapt.md` | Continuous resizability, iPhone Duo (`ArrangementView`, `reservedRegions`, vertical bars), and iPad layouts |
| `feel` | `references/feel.md` | Fluid spring choreography, interactive gestures, `.contentTransition(.numericText())`, and `Reduce Motion` parity |
| `harden` | `references/harden.md` | Offline-first resilience, `.interactiveDismissDisabled`, Undo state integrity, keyboard ergonomics, AX/VoiceOver, and Live Activities |
| `compare` | `references/compare.md` | Live Simulator A/B visual comparison producing side-by-side screenshots in a review artifact |

Core reference docs loaded automatically as needed:
- `references/craft-principles.md` — Cupertino Craft Floor, Canonical Gate filter, Restraint Rule, and cross-platform architecture
- `references/anti-patterns.md` — Complete SwiftUI anti-pattern catalog with canonical iOS 26/27 replacements

---

## Static Scanner (`swiftui-audit-scan.sh`)

Run the zero-dependency POSIX/bash scanner directly against any SwiftUI codebase:

```bash
./skills/lickable/scripts/swiftui-audit-scan.sh /path/to/YourApp
```

Flags:
- `--format markdown|json` (default: `markdown`)
- `--severity error|warn|info` (minimum severity filter; default: `info`)
- `--strict` (exit code 1 if any `error` findings exist)
- `--self-test` (run built-in positive/negative SwiftUI snippet self-test)

---

## Repository Structure

```text
Lickable/
├── plugin.json
├── README.md
├── LICENSE
├── CHARTER.md
├── .gitignore
├── assets/
│   └── logo.png
├── rules/
│   └── AGENTS.md
└── skills/
    └── lickable/
        ├── SKILL.md
        ├── references/
        │   ├── craft-principles.md
        │   ├── anti-patterns.md
        │   ├── init.md
        │   ├── audit.md
        │   ├── critique.md
        │   ├── polish.md
        │   ├── glass.md
        │   ├── adapt.md
        │   ├── feel.md
        │   ├── harden.md
        │   └── compare.md
        └── scripts/
            └── swiftui-audit-scan.sh
```

## License

Apache 2.0 — see [LICENSE](./LICENSE).
