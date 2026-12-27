---
name: lickable
description: Cross-cutting Apple-native SwiftUI design, audit, and polish skill for iOS 17/18+ through iOS 26/27 & Liquid Glass (with iPadOS and opt-in iPhone Duo support), architected for macOS/watchOS/visionOS overlays. Use for SwiftUI design direction (PRODUCT.md/BRAND.md), AST static auditing (`lickable detect`), environment discovery (`lickable doctor`), HIG critiques with Restraint scoring, surgical visual/tactile polish, Liquid Glass passes, continuous resizability, spring motion & haptics, offline/Undo/VoiceOver hardening, and live Simulator A/B visual comparisons.
---

# Lickable — Cross-Cutting Apple-Native SwiftUI Craft

> *"We made the buttons on the screen look so good you'll want to lick them."*

Lickable is a cross-cutting design, audit, and polish system for native Apple SwiftUI apps. It enforces the **Cupertino Craft Floor** — canonical Apple HIG structure, restraint over invented chrome, authored brand identity in the layers Apple leaves open, deterministic Swift AST auditing, and live Simulator verification.

- **Deployment-Target Aware Floor:** Base native craft applies from **iOS 17/18+** upward. **Liquid Glass** rules (`liquid-glass` Lick, `glass` pass) auto-enable when the project targets **iOS 26+**. **iPhone Duo** checks (`iphone-duo` Lick) run only when opted in via `PRODUCT.md` or when a Duo target/runtime is detected.
- **Cross-Platform Extension Seam:** Shared core principles (`craft-principles.md`) + composable rule packs (**Licks**) so macOS, watchOS, and visionOS overlays plug in cleanly.
- **Cross-Harness:** Works across Antigravity, Claude Code, Codex, Cursor, OpenCode, and any Agent Skills host via the self-bootstrapping `scripts/lickable` Swift CLI shim.

---

## Core Philosophy (Cupertino Craft Floor)

1. **Native Floor, Authored Identity:** Apple HIG and native SwiftUI controls govern structure, navigation, lists, forms, sheets, and semantic surfaces. Brand personality expresses through accent color, typography voice, iconography/app icon craft, tactile haptics & spring physics, empty states, and **1–2 intentional Signature Moments** documented in `BRAND.md`.
2. **Restraint Penalty:** Actively *penalize* invented chrome (inline `"Tip: … Got it"` list footers, persistent global `Offline` toolbar badges on `offline-first` screens, colliding floating keyboard `"Done"` pills, pinned bottom save bars inside sheets, redundant badges/dividers). Apple's flagship apps (**Books, Notes, Mail, Reminders, Music**) are the canonical bar.
3. **Canonical Gate:** Before adding or keeping any custom view, surface, or chrome, ask:
   - *Does SwiftUI on the app's deployment target already provide a native control or container for this?*
   - *Would Apple Books, Notes, Mail, Reminders, or Music put this chrome here?*
   - *Is this explicitly one of the app's 1–2 documented `BRAND.md` Signature Moments?*
4. **Phased, Screen-Scoped Remediation:** Remediate **one screen or user flow at a time**, re-verifying live on the Simulator after each phase to catch layout jumps, contrast issues, and VoiceOver regressions immediately.

---

## Authoritative Apple Resource Cascade (3-Tier Routing)

Never guess or rely on stale API memory. Resolve Apple HIG and SwiftUI specifics through this 3-tier cascade (discovered automatically by `scripts/lickable doctor --json` and cached in `.lickable/env.json`):

1. **Tier 1 — Local On-Disk Xcode & Installed Apple Skills (Offline, Zero Latency):**
   - **Xcode Bundled Documentation:** `$(xcode-select -p)/../PlugIns/IDEIntelligenceChat.framework/Versions/A/Resources/AdditionalDocumentation/*.md` (e.g., `SwiftUI-Implementing-Liquid-Glass-Design.md`, `SwiftUI-New-Toolbar-Features.md`, `WidgetKit-Implementing-Liquid-Glass-Design.md`, `Implementing-Assistive-Access-in-iOS.md`, `AppIntents-Updates.md`).
   - **Installed Cooperating Apple Skills:** Load and defer API specifics to installed specialist skills when present: `swiftui-specialist`, `swiftui-whats-new-27`, `swiftui-liquid-glass`, `swiftui-iphone-duo`, `swiftui-pro`, `app-resizability`, `app-intents-specialist`, `app-intents-whats-new-27`, `photokit`, `building-document-based-swiftui-applications`.
2. **Tier 2 — Direct Apple `.md` Endpoints (Zero Extra Tooling):**
   - **API Reference:** `https://developer.apple.com/documentation/{framework}/{symbol}.md`
   - **Human Interface Guidelines:** `https://developer.apple.com/tutorials/data/design/human-interface-guidelines/{topic}.md` *(use `.json` fallback if a landing page omits `.md`)*
3. **Tier 3 — Sosumi Booster (Optional CLI / MCP / Skill):**
   - When `sosumi` CLI, Sosumi MCP, or the `sosumi` skill is available, prefer it for full-text Apple doc search, WWDC transcripts, and external Swift-DocC packages.

---

## Command Routing (Progressive Disclosure)

Read **only** the reference playbook(s) needed for the requested pass. Never load all references up front.

| Command / User Intent | Load First | CLI / Supporting Reference |
| :--- | :--- | :--- |
| **`init`** — establish `PRODUCT.md`, `BRAND.md` (YAML frontmatter), `.lickable/env.json` | `references/init.md` | `scripts/lickable doctor --json`, `references/craft-principles.md` |
| **`doctor`** — probe Xcode, Simulators, FlowDeck, RocketSim, PhoneRig, Sosumi, Apple docs & skills | *(run CLI directly)* | `scripts/lickable doctor` (or `--json`) |
| **`licks`** — list rule packs (Licks), active deployment/config selection, and rules | *(run CLI directly)* | `scripts/lickable licks` (or `--json`) |
| **`audit`** — Swift AST static scan (`lickable detect`) + live Simulator verification matrix | `references/audit.md` | `scripts/lickable detect`, `references/anti-patterns.md` |
| **`critique`** — 7-pillar Apple HIG UX critique with connectivity-aware Restraint Penalty (`LK-01`, …) | `references/critique.md` | `references/craft-principles.md`, `references/anti-patterns.md` |
| **`polish`** — surgical visual & tactile finish (alignment, zero-jump, haptics, states) | `references/polish.md` | `references/anti-patterns.md` |
| **`glass`** — iOS 26+ Liquid Glass surfaces, containers, tinting, media backdrops *(auto-skipped on iOS <26)* | `references/glass.md` | `SwiftUI-Implementing-Liquid-Glass-Design.md`, `swiftui-liquid-glass` |
| **`adapt`** — continuous resizability, iPad Split View / Stage Manager, opt-in iPhone Duo continuity | `references/adapt.md` | `app-resizability`, `swiftui-iphone-duo` (when targeting Duo) |
| **`feel`** — fluid spring choreography, gestures, `numericText`, `@Animatable` (iOS 26+), Reduce Motion | `references/feel.md` | `swiftui-specialist` (if installed) |
| **`harden`** — connectivity posture, dismiss guards, Undo integrity, keyboard, AX/VoiceOver | `references/harden.md` | `Implementing-Assistive-Access-in-iOS.md`, `references/anti-patterns.md` |
| **`compare`** — live Simulator A/B visual comparison with side-by-side screenshots | `references/compare.md` | `references/craft-principles.md` |
| **`ignores` / `context`** — manage `.lickable/ignores.json` rationales or print token-efficient project context | *(run CLI directly)* | `scripts/lickable ignores`, `scripts/lickable context` |
| **General SwiftUI UI review / feature craft** | `references/craft-principles.md` | `references/anti-patterns.md` |

---

## Capability-Based Adapter Routing

Check `.lickable/env.json` (generated by `lickable init` / `lickable doctor --write-env`) or run `scripts/lickable doctor --json` to pick the best available tool for each verification job:

- **Build, Run & Simulator Lifecycle:** `flowdeck` → `xcodebuild` + `xcrun simctl`
- **VoiceOver AX Tree & Element-ID Interaction:** `rocketsim` → `phonerig` (`get_ui_tree`) → `flowdeck ui` → Xcode Accessibility Inspector
- **Screenshots & Appearance / Dynamic Type Matrix:** `flowdeck` → `phonerig` → `rocketsim` → `xcrun simctl io/ui`
- **Apple HIG & Framework Lookup:** Local `Xcode AdditionalDocumentation` & installed Apple skills → `sosumi` (MCP/CLI/skill) → direct `developer.apple.com/.../*.md` endpoints

---

## Project Contract Hygiene

- Team-shared contracts live in git: `PRODUCT.md`, `BRAND.md` (with structured YAML frontmatter for deployment targets, connectivity posture, tokens, and Signature Moments), and optional `.lickable/config.json` and `.lickable/ignores.json`.
- Machine-local tool inventory lives in `.lickable/env.json` (gitignored).
- Keep `BRAND.md` timeless and concise — accent palette, typography voice, 1–2 Signature Moments, and explicit native contracts — never pixel-brittle screen checklists.
