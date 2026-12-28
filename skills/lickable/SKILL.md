---
name: lickable
description: Cross-cutting Apple-native SwiftUI design, AST audit, WCAG contrast, visual comparison, and craft toolkit for iOS 17/18+ through iOS 26/27 & Liquid Glass, iPadOS, opt-in iPhone Duo, macOS, watchOS, and visionOS. Use for SwiftUI design direction (PRODUCT.md/BRAND.md), Design Souls (12 built-in designer Standards like Ive, Rams, Mies, Duarte + custom Originals), pre-code UX shaping, AST static auditing (`lickable detect`), Asset Catalog WCAG contrast (`lickable contrast`), environment discovery (`lickable doctor`), HIG critiques with Restraint scoring, subtraction (`distill`), microcopy (`clarify`), onboarding (`onboard`), token extraction (`extract`), color/type tuning (`palette`, `typeset`), Liquid Glass (`glass`), continuous resizability (`adapt`), motion (`feel`), Signature Moment craft (`delight`), 120fps performance (`optimize`), surgical polish (`polish`), hardening (`harden`), Widgets/Live Activities (`surfaces`), live Simulator A/B contact sheets (`compare`), `#if DEBUG` variant switching (`live`), and platform overlays (`macos`, `watchos`, `visionos`).
---

# Lickable — Cross-Cutting Apple-Native SwiftUI Craft

> *"We made the buttons on the screen look so good you'll want to lick them."*

Lickable is a cross-cutting design, audit, and craft system for native Apple SwiftUI apps. It enforces the **Cupertino Craft Floor** — canonical Apple HIG structure, restraint over invented chrome, authored brand identity in the layers Apple leaves open, deterministic SwiftSyntax AST & Asset Catalog WCAG contrast auditing, and live Simulator verification.

- **Deployment-Target Aware Floor:** Base native craft applies from **iOS 17/18+** upward. **Liquid Glass** rules (`liquid-glass` Lick, `glass` pass) auto-enable when the project targets **iOS 26+**. **iPhone Duo** checks (`iphone-duo` Lick) run only when opted in via `PRODUCT.md` or when a Duo target/runtime is detected.
- **Licks & Soul:** Shared Cupertino Craft Floor (`references/craft-principles.md`) + 9 composable rule packs (**Licks**) + **12 built-in Designer Souls** (Standards in `souls/` + custom user **Originals**) + dedicated platform overlays for **macOS**, **watchOS**, and **visionOS** (`references/platforms/`).
- **Cross-Harness:** Works across Antigravity, Claude Code, Codex, Cursor, OpenCode, and any Agent Skills host via the self-bootstrapping `scripts/lickable` Swift CLI shim.

---

## Core Philosophy (Cupertino Craft Floor)

1. **Native Floor, Authored Identity & Soul:** Apple HIG and native SwiftUI controls govern structure, navigation, lists, forms, sheets, and semantic surfaces. Brand personality — optionally guided by a declared **Soul** (`BRAND.md` `soul:`) — expresses through accent color, typography voice, iconography/app icon craft, tactile haptics & spring physics, empty states, and **1–2 intentional Signature Moments**.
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
   - **Xcode Bundled Documentation:** `$(xcode-select -p)/../PlugIns/IDEIntelligenceChat.framework/Versions/A/Resources/AdditionalDocumentation/*.md`
   - **Installed Cooperating Apple Skills:** Defer API specifics to installed specialist skills when present (`swiftui-specialist`, `swiftui-whats-new-27`, `swiftui-liquid-glass`, `swiftui-iphone-duo`, `swiftui-pro`, `app-resizability`, `app-intents-specialist`, `app-intents-whats-new-27`, `photokit`, `building-document-based-swiftui-applications`).
2. **Tier 2 — Direct Apple `.md` Endpoints (Zero Extra Tooling):**
   - **API Reference:** `https://developer.apple.com/documentation/{framework}/{symbol}.md`
   - **Human Interface Guidelines:** `https://developer.apple.com/tutorials/data/design/human-interface-guidelines/{topic}.md` *(use `.json` fallback if a landing page omits `.md`)*
3. **Tier 3 — Sosumi Booster (Optional CLI / MCP / Skill):**
   - Prefer `sosumi` when detected for full-text Apple doc search, WWDC transcripts, and external Swift-DocC packages.

---

## Command Routing (Progressive Disclosure by Lifecycle)

Read **only** the reference playbook(s) needed for the requested pass. Never load all references up front.

### Setup & Discovery
| Command | Load First | CLI / Primary Apple Resource |
| :--- | :--- | :--- |
| **`init`** — scaffold `PRODUCT.md`, `BRAND.md` (YAML frontmatter + optional Soul), `.lickable/env.json` | `references/init.md` | `scripts/lickable doctor --json` |
| **`soul`** — adopt a designer Standard (Ive, Rams, Mies, Duarte, …), blend two, or compose a custom Original | `references/soul.md` | `scripts/lickable soul list\|show\|use\|blend\|compose` |
| **`document`** — reverse-engineer / sync `BRAND.md` from existing code & Asset Catalogs | `references/document.md` | `scripts/lickable context`, `scripts/lickable contrast` |
| **`doctor`** — probe Xcode, Simulators, FlowDeck, RocketSim, PhoneRig, Sosumi, Apple docs & skills | *(run CLI directly)* | `scripts/lickable doctor [--json] [--write-env]` |
| **`licks` / `ignores` / `context`** — inspect rule packs, manage suppressions, emit project summary | *(run CLI directly)* | `scripts/lickable licks`, `ignores`, `context` |

### Plan
| Command | Load First | Primary Apple Resource |
| :--- | :--- | :--- |
| **`shape`** — pre-code UX & SwiftUI navigation/modality/state architecture brief | `references/shape.md` | `SwiftUI-New-Toolbar-Features.md`, HIG `navigation-and-search`, `modality`, `sheets` |

### Review
| Command | Load First | CLI / Primary Apple Resource |
| :--- | :--- | :--- |
| **`audit`** — SwiftSyntax AST scan + Asset Catalog contrast + live Simulator matrix & AX check | `references/audit.md` | `scripts/lickable detect`, `scripts/lickable contrast`, `references/anti-patterns.md` |
| **`critique`** — 7-pillar Apple HIG UX critique with connectivity-aware Restraint Penalty (`LK-01`, …) | `references/critique.md` | `references/craft-principles.md`, `references/anti-patterns.md` |

### Refine
| Command | Load First | Primary Apple Resource |
| :--- | :--- | :--- |
| **`distill`** — Cupertino subtraction pass: delete redundant chrome, collapse toolbars, quiet noise | `references/distill.md` | `SwiftUI-New-Toolbar-Features.md`, HIG `layout`, `toolbars` |
| **`clarify`** — Apple HIG microcopy, verb-specific destructive labels, VoiceOver copy, String Catalogs | `references/clarify.md` | `swiftui-specialist`, HIG `writing`, `alerts`, `inclusion` |
| **`onboard`** — value-first launch, just-in-time permissions, native `TipKit`, warm empty states | `references/onboard.md` | HIG `onboarding`, `privacy`, `TipKit` docs |
| **`extract`** — extract repeated inline styles into `.colorset`, `ButtonStyle`/`LabelStyle`, `ViewModifier`, `@Entry` | `references/extract.md` | `swiftui-specialist`, `scripts/lickable contrast` |
| **`palette`** — semantic surfaces, Light/Dark/Elevated Dark/High Contrast tuning, WCAG AA/AAA | `references/palette.md` | `scripts/lickable contrast`, HIG `color`, `dark-mode` |
| **`typeset`** — Dynamic Type, `.fontDesign`, `@ScaledMetric`, optical line lengths, SF Symbol harmony | `references/typeset.md` | `swiftui-specialist`, HIG `typography`, `sf-symbols` |
| **`glass`** — iOS 26+ Liquid Glass layer separation, `GlassEffectContainer`, bare symbols *(auto-skipped iOS <26)* | `references/glass.md` | `SwiftUI-Implementing-Liquid-Glass-Design.md`, `swiftui-liquid-glass`, HIG `materials` |
| **`adapt`** — continuous resizability, iPad Split View / Stage Manager, opt-in iPhone Duo continuity | `references/adapt.md` | `app-resizability`, `swiftui-iphone-duo`, HIG `layout`, `split-views` |
| **`feel`** — fluid spring physics, gestures, `numericText`, `@Animatable` (iOS 26+), Reduce Motion | `references/feel.md` | `swiftui-specialist`, HIG `motion`, `playing-haptics` |
| **`delight`** — Signature-Moment-budgeted elevation (Metal shaders, `MeshGradient`, `scrollTransition`, zoom, App Icon) | `references/delight.md` | `SwiftUI-Implementing-Liquid-Glass-Design.md`, HIG `app-icons`, `motion` |
| **`optimize`** — 120fps ProMotion feel, `@Observable` granularity, `ForEach` fast path, async image caching | `references/optimize.md` | `swiftui-specialist`, `swiftui-whats-new-27` |
| **`polish`** — final surgical pre-ship finish on one screen/flow (alignment, concentricity, zero-jump, states) | `references/polish.md` | `references/anti-patterns.md`, HIG `layout` |
| **`harden`** — connectivity posture, `.interactiveDismissDisabled`, Undo integrity, keyboard, VoiceOver tree | `references/harden.md` | `Implementing-Assistive-Access-in-iOS.md`, HIG `accessibility`, `undo-and-redo`, `keyboards` |
| **`surfaces`** — optional pass for WidgetKit, ActivityKit Live Activities & Dynamic Island, Control Center, Snippets | `references/surfaces.md` | `WidgetKit-Implementing-Liquid-Glass-Design.md`, `app-intents-specialist`, HIG `widgets`, `live-activities` |

### Verify
| Command | Load First | Supporting Reference |
| :--- | :--- | :--- |
| **`compare`** — live Simulator A/B visual comparison via native CoreGraphics contact sheets + HTML gallery | `references/compare.md` | `scripts/lickable compare`, `references/craft-principles.md` |
| **`live`** — temporary `#if DEBUG` in-app SwiftUI variant switcher with clean automatic teardown | `references/live.md` | `references/compare.md` |
| **`install` / `update`** — detect & install Lickable across Antigravity, Claude Code, Cursor, Codex, OpenCode | *(run CLI directly)* | `scripts/lickable install [--dry-run]`, `update` |

### Apple Ecosystem Platform Overlays (Auto-Activated by Project Targets)
| Platform | Overlay Playbook | Auto-Enabled Lick |
| :--- | :--- | :--- |
| **macOS** | `references/platforms/macos.md` | `macos` (`LK-MAC01`–`LK-MAC03`) |
| **watchOS** | `references/platforms/watchos.md` | `watchos` (`LK-WCH01`–`LK-WCH03`) |
| **visionOS** | `references/platforms/visionos.md` | `visionos` (`LK-VIS01`–`LK-VIS03`) |

---

## Capability-Based Adapter Routing

Check `.lickable/env.json` (generated by `lickable init` / `lickable doctor --write-env`) or run `scripts/lickable doctor --json` to pick the best available tool for each job:

- **Build, Run & Simulator Lifecycle:** `flowdeck` → `xcodebuild` + `xcrun simctl`
- **VoiceOver AX Tree & Element-ID Interaction:** `rocketsim` → `phonerig` (`get_ui_tree`) → `flowdeck ui` → Xcode Accessibility Inspector
- **Screenshots & Appearance / Dynamic Type Matrix:** `flowdeck` → `phonerig` → `rocketsim` → `xcrun simctl io/ui`
- **Apple HIG & Framework Lookup:** Local `Xcode AdditionalDocumentation` & installed Apple skills → `sosumi` (MCP/CLI/skill) → direct `developer.apple.com/.../*.md` endpoints

---

## Project Contract Hygiene

- Team-shared contracts live in git: `PRODUCT.md`, `BRAND.md` (YAML frontmatter for targets, active Soul, tokens, and Signature Moments), custom project Souls in `.lickable/souls/*.md`, and optional `.lickable/config.json` and `.lickable/ignores.json`.
- Machine-local tool inventory lives in `.lickable/env.json` (gitignored).
- Keep `BRAND.md` timeless and concise — accent palette, typography voice, 1–2 Signature Moments, and explicit native contracts — never pixel-brittle screen checklists.
