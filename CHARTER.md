# Lickable

> Graduated from Mission Control Incubator (`lickable`) on 2026-12-26.

# Lickable — Cross-Cutting Apple-Native SwiftUI Craft Skill & Plugin

## Vision & Problem Statement

**Lickable** is an Apple-native counterpart to `impeccable` — a modular, command-driven design, audit, and polish **Agent Skill + Antigravity Plugin** for **native SwiftUI apps**.

- **v1 Platform Focus:** iOS, iPadOS, and iPhone Duo (iOS 26/27 & Liquid Glass), architected with shared core craft principles and modular platform overlays so **macOS, watchOS, and visionOS** can be added cleanly in v2 without rewriting the core playbooks.
- **Name Origin:** Steve Jobs's Mac OS X Aqua quote (*"so good you'll want to lick them"*) — tactile, effortless, unmistakably native Apple craft.

### Why It Exists

Trialing web-first design skills (`impeccable`) on a real iOS 27 / iPhone Duo SwiftUI app (PageOne) revealed a structural mismatch: web design-director heuristics repeatedly fought canonical iOS craft:
- Invented 21 non-canonical UI patterns (hardcoded hex grounds + `.scrollContentBackground(.hidden)`, custom Sign in with Apple buttons, custom row highlights, `matchedGeometryEffect` segmented pills, `ScrollView` card stacks instead of `Form`/`List(.insetGrouped)`, `GeometryReader` progress bars, and hardcoded bezel/toast offsets).
- Chased generic Nielsen heuristic scores (3 → 4) by inventing nagging, non-native chrome: inline `"Tip: … Got it"` list footers, global `Offline` toolbar badges on offline-first apps, and colliding floating keyboard `"Done"` pills (`ToolbarItemGroup(placement: .keyboard)`).
- Ran web `PostToolUse` hooks on Swift edits, let stale `DESIGN.md` docs drag iterations backward, and introduced regressions by batch-editing 35 files at once.

Yet the genuinely valuable discipline — clear brand direction (`BRAND.md`), Dynamic Type AX stress-testing, WCAG AA contrast verification, VoiceOver tree hygiene, unsaved-form dismiss guards, and Undo state restoration — belongs in a **native-first Apple workflow** with zero web bias.

## Cross-Cutting Architecture

Lickable is intentionally **cross-cutting** along three dimensions:

1. **Cross-Lifecycle (Always-On Guardrails + Focused Passes):** Operates across every phase of building a SwiftUI app — from initial identity (`init`) and day-to-day feature work (lean always-on `rules/AGENTS.md` floor) through deterministic scanning (`audit`), HIG-pillar review (`critique`), surgical visual/tactile refinement (`polish`, `glass`, `adapt`, `feel`, `harden`), and live A/B evaluation (`compare`).
2. **Cross-Skill Cooperation (Zero Duplication):** Composes cleanly with official/specialist Apple skills when installed (`swiftui-whats-new-27`, `swiftui-iphone-duo`, `swiftui-liquid-glass`, `swiftui-specialist`, `app-resizability`, `swiftui-pro`, `app-intents-specialist`, `photokit`, etc.) — delegating API minutiae to them while owning the cross-cutting craft, restraint, layout, accessibility, and live visual verification layer.
3. **Cross-Harness & Cross-Platform Ready:** Ships in dual format — universal Agent Skill (`npx skills add`) + Antigravity Plugin (`plugin.json`) — with zero host lock-in in its playbooks or POSIX/bash static scanner, supporting **FlowDeck**, **RocketSim**, **PhoneRig**, or plain Xcode Simulator (`xcrun simctl`) for live verification, and separating shared Cupertino Craft Floor rules from platform-specific overlays (iOS/iPadOS/iPhone Duo in v1; macOS/watchOS/visionOS in v2).

## Core Philosophy ("Cupertino Craft Floor")

1. **Native Floor, Authored Identity:** Apple HIG & native SwiftUI controls govern structure, navigation, forms, lists, sheets, and semantic surfaces. Brand personality expresses through accent color, typography voice, iconography/app icon craft, tactile haptics & spring motion, empty states, and 1–2 intentional signature moments.
2. **Restraint Penalty:** Actively penalizes invented chrome (inline list tips, redundant offline banners, floating keyboard `"Done"` pills, superfluous badges/dividers). Apple's own iOS 27 apps (Books, Notes, Mail, Reminders, Music) are the canonical bar.
3. **Skill Cooperation:** Delegate framework/API specifics to installed Apple/SwiftUI specialist skills rather than duplicating or contradicting them.
4. **Native Verification & Phased Polish:** Verify live on iOS simulators (compact iPhone + unfolded iPhone Duo; Light, Dark, Elevated Dark, Accessibility Extra Large Dynamic Type, and live VoiceOver AX tree). Remediate in small, screen-scoped phases and render side-by-side A/B screenshots for genuine aesthetic tradeoffs.

## v1 Deliverables

- Dual-format repository (`plugin.json` + `skills/lickable/SKILL.md` + `rules/AGENTS.md`)
- 11 focused on-demand reference playbooks (`craft-principles`, `anti-patterns`, `init`, `audit`, `critique`, `polish`, `glass`, `adapt`, `feel`, `harden`, `compare`)
- Zero-dependency POSIX/bash SwiftUI static scanner (`skills/lickable/scripts/swiftui-audit-scan.sh`) with self-test fixtures
- High-contrast Aqua/Liquid Glass square plugin logo (`assets/logo.png`)
