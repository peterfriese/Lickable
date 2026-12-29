---
schema_version: 1
cupertino_neighbors: ["Notes", "Reminders"]
accent_color: "AccentColor"
typography_design: "default"
signature_moments:
  - id: "pour-over-bloom-ring"
    name: "Pour-Over Bloom & Step Timer Ring"
    owner: "Sources/Views/BrewTimerView.swift"
    rationale: "The tactile heart of RoastLog — a calm, high-contrast circular extraction dial visualizing pour-over stage arcs (Bloom, First Pour, Final Pour & Drawdown), live cumulative target water weight, monospaced countdown, and gentle haptic transitions."
---

# RoastLog — Brand & Native Craft Contract

## Cupertino Neighbor Bar
Apple Notes meets Apple Reminders and Clock: crisp editorial clarity, semantic grouped surfaces, native Liquid Glass floating navigation and action controls on iOS 26+, and dead-quiet chrome everywhere else.

## Authored Identity (Layers Apple Leaves Open)
- **Accent Color:** `AccentColor` — Roasted Copper / Espresso (`#9A3D10` Light, `#EA9A68` Dark, `#6E2705` Light High Contrast, `#F9BC93` Dark High Contrast), verified ≥4.5:1 WCAG AA (≥7.0:1 High Contrast) across Light, Dark, and Elevated Dark surfaces.
- **Secondary Semantic Tokens:** `RoastGold` (5-star rating highlights) and `BloomTint` (timer stage accent), each with explicit Light, Dark, and High Contrast Asset Catalog variants.
- **Typography Voice:** System SF Pro Dynamic Type for all UI chrome; `.monospacedDigit()` + `.contentTransition(.numericText())` on all ratios, temperatures, weights, and timers; `.rounded` Dynamic Type for the Brew Timer focal readout.
- **Iconography:** SF Symbols with bare glyphs inside toolbar and Liquid Glass controls (`"plus"`, `"play.fill"`, `"pause.fill"`, `"arrow.counterclockwise"`, `"forward.end.fill"`, `"star"`, `"timer"`).
- **Motion & Haptics:** Crisp `.snappy` springs for state transitions, declarative `.sensoryFeedback` on stage completions, brew saves, and favorites, with full `@Environment(\.accessibilityReduceMotion)` parity.
- **Copy Voice:** Warm, precise barista vocabulary, verb-specific destructive labels (`"Delete Brew"`, `"Discard Brew"`), zero nagging tooltips or invented banners.

## Signature Moments (Budget: 1 of 2)
1. **Pour-Over Bloom & Step Timer Ring (`pour-over-bloom-ring`):** Owned by `Sources/Views/BrewTimerView.swift`. A precision circular multi-stage timer dial showing active pour-over phase progression, cumulative target water weight, elapsed/remaining readout, and tactile feedback on each pour stage transition.

## Explicit Native Contracts (Do Not Violate)
- Standard lists and detail specs use `List(.insetGrouped)` / `Form` with untouched semantic surfaces (`Color(.systemGroupedBackground)` / `Color(.secondarySystemGroupedBackground)`).
- Modal sheets wrap `Form` in `NavigationStack`, use top-bar `.cancellationAction` / `.confirmationAction`, and guard dirty edits with `.interactiveDismissDisabled` plus a `"Discard Changes"` confirmation dialog.
- Liquid Glass stays strictly on floating chrome (`TabView`, navigation toolbars, timer control cluster in `GlassEffectContainer`), never on scrolling list rows or content cards.
- Zero invented chrome: no inline dismissible tip footers, no global offline badges, no floating keyboard `"Done"` pills, and no pinned bottom save bars in sheets.
- Continuous layout adaptivity across compact iPhone and regular iPad widths via `AnyLayout`, `ViewThatFits`, and adaptive containers (no `UIScreen.main` or `UIDevice` idiom checks).
