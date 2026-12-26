---
name: lickable
description: Cross-cutting Apple-native SwiftUI design, audit, and polish skill for iOS, iPadOS, and iPhone Duo (iOS 26/27 & Liquid Glass), architected for macOS/watchOS/visionOS expansion. Use for SwiftUI design direction (PRODUCT.md/BRAND.md), canonical HIG audits, Restraint-penalized UX critiques, surgical visual/tactile polish, Liquid Glass passes, continuous Duo/iPad adaptivity, spring motion & haptics, offline/Undo/VoiceOver hardening, and live Simulator A/B visual comparisons.
---

# Lickable — Cross-Cutting Apple-Native SwiftUI Craft

> *"We made the buttons on the screen look so good you'll want to lick them."*

Lickable is a cross-cutting design, audit, and polish system for native Apple SwiftUI apps. It enforces the **Cupertino Craft Floor** — canonical Apple HIG structure, restraint over invented chrome, authored brand identity in the layers Apple leaves open, and live Simulator verification.

- **v1 Target Platforms:** iOS, iPadOS, and iPhone Duo (iOS 26/27 & Liquid Glass).
- **v2 Extension Seam:** Shared core principles (`craft-principles.md`) + platform-specific overlays so macOS, watchOS, and visionOS plug in cleanly without rewriting the command workflows.
- **Cross-Cutting Posture:** Works across the full app lifecycle (greenfield `init`, everyday feature building, pre-release `audit`/`critique`, focused craft passes, and `compare` reviews) and works across any Agent Skills host (Antigravity, Claude Code, Codex, Cursor, OpenCode).

---

## Core Philosophy (Cupertino Craft Floor)

1. **Native Floor, Authored Identity:** Apple HIG and native SwiftUI controls govern structure, navigation, lists, forms, sheets, and semantic surfaces. Brand personality expresses through accent color, typography voice, iconography/app icon craft, tactile haptics & spring physics, empty states, and **1–2 intentional signature moments** documented in `BRAND.md`.
2. **Restraint Penalty:** Actively *penalize* invented chrome (inline `"Tip: … Got it"` list footers, global `Offline` toolbar badges on offline-first screens, floating keyboard `"Done"` pills, pinned bottom save bars inside sheets, redundant badges/dividers). Apple's own iOS 27 apps (**Books, Notes, Mail, Reminders, Music**) are the canonical bar.
3. **Canonical Gate:** Before adding or keeping any custom view, surface, or chrome, ask:
   - *Does SwiftUI / iOS 26–27 already provide a native control or container for this?*
   - *Would Apple Books, Notes, Mail, Reminders, or Music put this chrome here?*
   - *Is this explicitly one of the app's 1–2 documented `BRAND.md` signature moments?*
4. **Phased, Screen-Scoped Remediation:** Never batch-fix dozens of findings across the entire repo in one sweep. Remediate **one screen or user flow at a time**, re-verifying live on the Simulator after each phase to catch layout jumps, curtain collapses, and AX regressions immediately.

---

## Cross-Skill Cooperation (Never Duplicate Apple APIs)

Lickable owns **cross-cutting craft, restraint, layout discipline, accessibility, and live Simulator verification**. Whenever specialist Apple/SwiftUI skills are installed in the user's environment, **load and defer API specifics to them** rather than duplicating or contradicting them:

| Concern | Cooperating Skill (when installed) | Lickable's Role |
| :--- | :--- | :--- |
| iOS 27 SwiftUI APIs (`@State` macro, `reorderable()`, `swipeActionsContainer()`, toolbar overflow, `AsyncImage`) | `swiftui-whats-new-27` | Enforce canonical sheet/toolbar/list craft & verify live |
| iPhone Duo (`ArrangementView`, `reservedRegions`, fold posture) | `swiftui-iphone-duo` | Audit compact ↔ unfolded continuity & visual polish (`adapt`) |
| Liquid Glass modifiers, morphing, container rules | `swiftui-liquid-glass` | Audit contrast, symbol hygiene, backdrop clarity, restraint (`glass`) |
| SwiftUI perf, `@Observable`, `ForEach` identity, `@Animatable`, localization | `swiftui-specialist`, `swiftui-pro` | Catch visual jumps, identity flicker, AX & Dynamic Type issues |
| Resizable windows, removing `UIScreen.main` / `UIDevice` / `interfaceOrientation` | `app-resizability` | Static scan + live multi-width Simulator verification (`adapt`) |
| App Intents / Shortcuts / Interactive Snippets | `app-intents-specialist`, `app-intents-whats-new-27` | Keep snippet & intent flows visually restrained & consistent |
| Live Simulator build / run / capture / AX inspection | `flowdeck`, `rocketsim`, `phonerig` (or `xcrun simctl`) | Drive cross-device verification matrices (`audit`, `compare`) |

---

## Command Routing (Progressive Disclosure)

Read **only** the reference playbook(s) needed for the requested pass. Never load all 11 references up front.

| Command / User Intent | Load First | Also Load When Relevant |
| :--- | :--- | :--- |
| **`init`** — establish app identity, `PRODUCT.md`, `BRAND.md`, native contracts | `references/init.md` | `references/craft-principles.md` |
| **`audit`** — deterministic SwiftUI static scan + live Simulator matrix check | `references/audit.md` | `references/anti-patterns.md` + run `scripts/swiftui-audit-scan.sh` |
| **`critique`** — 7-pillar Apple HIG UX critique with Restraint Penalty (`LK-01`, …) | `references/critique.md` | `references/craft-principles.md`, `references/anti-patterns.md` |
| **`polish`** — surgical visual & tactile finish (alignment, zero-jump, haptics, states) | `references/polish.md` | `references/anti-patterns.md` |
| **`glass`** — iOS 26/27 Liquid Glass surfaces, containers, tinting, media backdrops | `references/glass.md` | `references/anti-patterns.md`, `swiftui-liquid-glass` (if installed) |
| **`adapt`** — continuous resizability, iPhone Duo, iPad split/compact-regular pass | `references/adapt.md` | `references/anti-patterns.md`, `app-resizability` / `swiftui-iphone-duo` |
| **`feel`** — fluid spring choreography, gestures, `numericText`, Reduce Motion parity | `references/feel.md` | `swiftui-specialist` (if installed) |
| **`harden`** — offline-first, dismiss guards, Undo, keyboard, AX/VoiceOver, Live Activities | `references/harden.md` | `references/anti-patterns.md` |
| **`compare`** — live Simulator A/B visual comparison with side-by-side screenshots | `references/compare.md` | `references/craft-principles.md` |
| **General SwiftUI UI review / feature craft** | `references/craft-principles.md` | `references/anti-patterns.md` |

---

## Verification Adapter Priority (Cross-Harness)

Always verify visual and accessibility changes on a **live iOS Simulator** (never browser tooling and never web `PostToolUse` hooks on `.swift` files). Pick the best tool available in the current environment:

1. **FlowDeck** (`flowdeck` CLI / skill) — preferred for Apple build, run, simulator lifecycle, screenshots, and UI automation when installed.
2. **RocketSim** (`rocketsim` CLI / skill) — preferred for fast accessibility tree snapshots, element-ID interaction, and screen-hash race protection when installed.
3. **PhoneRig** (`phonerig` MCP) — great for interactive live mirror, UI tree inspection, and screenshots when connected.
4. **Xcode CLI fallback** (`xcrun simctl io booted screenshot`, `xcrun simctl ui booted appearance dark`, `xcodebuild`) — universal zero-extra-tooling fallback when none of the above are installed.

---

## Context Hygiene (Prevent Stale Design Drift)

- Before editing UI, check whether the project has `PRODUCT.md` and `BRAND.md` (not a stale web `DESIGN.md`).
- If an existing `DESIGN.md` contradicts canonical iOS 26/27 controls (e.g., prescribes custom hex page backgrounds, custom pill segmented controls, or web-style floating toolbars), **flag the conflict to the user** and propose updating or superseding it with `BRAND.md` via `lickable init` rather than blindly obeying stale web specs.
- Keep `BRAND.md` timeless and concise: accent palette, typography voice, 1–2 signature moments, and explicit native contracts — never hardcoded pixel offsets or screen-by-screen checklists that rot after two commits.
