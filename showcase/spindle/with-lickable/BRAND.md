---
schema_version: 1
cupertino_neighbors: ["Music", "Books"]
accent_color: "AccentColor"
typography_design: "serif"
signature_moments:
  - id: "procedural-vinyl-sleeve"
    name: "Procedural Modernist Vinyl Sleeve Artwork"
    owner: "Sources/Components/VinylSleeveArtwork.swift"
    rationale: "Every record generates crisp, distinctive geometric and typographic sleeve artwork inspired by Blue Note, Impulse!, and ECM pressings so the library feels tactile and alive with zero placeholder icons."
  - id: "now-spinning-glass-bar"
    name: "Liquid Glass Now Spinning Accessory"
    owner: "Sources/Views/NowSpinningBar.swift"
    rationale: "A persistent iOS 26 Liquid Glass floating playback bar anchored via safeAreaBar with GlassEffectContainer and bare SF Symbols that refracts scrolling sleeve artwork underneath and opens the full queue sheet."
---

# Spindle — Brand & Native Craft Contract

## Cupertino Neighbor Bar
Apple Music meets Apple Books: gallery-grade artwork clarity and editorial warmth paired with dead-quiet canonical iOS 26 navigation, toolbars, lists, and sheets everywhere else.

## Authored Identity (Layers Apple Leaves Open)
- **Accent Color:** `AccentColor` — Warm Vinyl Crimson/Terracotta (`#A82A22` Light / `#7D1B15` High-Contrast Light; `#F58E5B` Dark / `#FFB085` High-Contrast Dark), verified ≥ 4.5:1 WCAG AA across Light, Dark, and Elevated Dark surfaces and ≥ 7.0:1 High Contrast.
- **Typography Voice:** Editorial `.serif` Dynamic Type for album titles and sleeve typography; native SF Pro for UI chrome; `.monospacedDigit()` with `.contentTransition(.numericText())` for track durations, release years, and spin counters.
- **Iconography:** Native SF Symbols with bare glyphs inside all toolbars and Liquid Glass controls (`plus`, `play.fill`, `pause.fill`, `forward.end.fill`, `heart`, `heart.fill`, `ellipsis`, `square.grid.2x2`, `list.bullet`).
- **Motion & Haptics:** Crisp `.snappy` springs for playback/favorite state changes; declarative `.sensoryFeedback` on Play Now, Favorite toggle, Queue additions, and Record Save; full Reduce Motion parity.
- **Copy Voice:** Calm, collector-authentic, verb-specific labels (`Play Now`, `Add to Queue`, `Delete Record`), zero nagging tooltips or artificial status badges.

## Signature Moments (Budget: 2)
1. **Procedural Modernist Vinyl Sleeve Artwork (`procedural-vinyl-sleeve`):** Owned by `VinylSleeveArtwork.swift` — deterministic geometric motifs, sleeve typography, subtle paper sheen, and curated record-label palettes derived from each record's metadata.
2. **Liquid Glass Now Spinning Accessory (`now-spinning-glass-bar`):** Owned by `NowSpinningBar.swift` — persistent iOS 26 `.safeAreaBar(edge: .bottom)` + `GlassEffectContainer` floating bar with mini sleeve art, album/track title, bare Play/Pause and Next Track controls, expanding into the Now Spinning & Listening Queue sheet.

## Explicit Native Contracts (Do Not Violate)
- Standard lists, tracklists, and forms use `List(.insetGrouped)` / `List(.plain)` / `Form` with untouched semantic surfaces (`Color(.systemBackground)`, `Color(.secondarySystemGroupedBackground)`).
- Never apply `.glassEffect()` to scrolling content rows or grid cards; reserve Liquid Glass strictly for floating chrome above content.
- Sheets wrap `Form` in `NavigationStack` with canonical top-bar `.cancellationAction` / `.confirmationAction` (no pinned bottom save bars, no colliding keyboard `"Done"` pills).
- Dirty forms enforce `.interactiveDismissDisabled(hasUnsavedChanges)` and discard confirmation when needed.
- Zero invented chrome (no inline `"Tip: … Got it"` footers, no `Offline` toolbar badges).
- Continuous layout adaptivity via `GridItem(.adaptive(minimum:))`, `AnyLayout`, and container geometry (never `UIScreen.main` or `UIDevice` idiom checks).
