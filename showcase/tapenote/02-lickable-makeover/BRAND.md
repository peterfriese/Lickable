---
schema_version: 1
cupertino_neighbors: ["Voice Memos", "Notes"]
accent_color: "AccentColor"
typography_design: "default"
signature_moments:
  - id: "precision-waveform-scrubber"
    name: "Milled Precision Waveform Scrubber & Optical Time Ruler"
    owner: "Sources/Views/WaveformView.swift"
    rationale: "Core tactile instrument of a field recorder: calibrated Braun/Nagra-inspired waveform bars, optical time ticks, chapter needles, and a live acoustic VU meter canvas during recording."
  - id: "liquid-glass-transport-dock"
    name: "iOS 26 Liquid Glass Floating Transport Dock"
    owner: "Sources/Views/ContentView.swift"
    rationale: "Persistent, effortless playback control and instant record trigger floating over the archive using native iOS 26 Liquid Glass surfaces and GlassEffectContainer."
---

# TapeNote — Brand & Native Craft Contract

## Cupertino Neighbor Bar
Dieter Rams / Braun TP1 & Nagra precision meets **Apple Voice Memos** and **Apple Notes**: honest, instrument-grade calm with zero decorative clutter, where every pixel serves acoustic capture, listening, or annotation.

## Authored Identity (Layers Apple Leaves Open)
- **Accent Color:** Braun Signal Red (`AccentColor`, Light `#B52217` / Dark `#FF7D66`, High Contrast tuned, WCAG AA ≥5.5:1 verified across Light, Dark, and Elevated Dark) reserved strictly for recording state, active playhead/scrubber needles, and primary actions. Supporting calibrated Asset Catalog tokens: `MarkerAmber` (chapter markers, pin tint, VU caution), `InstrumentInk` (optical ruler ticks, milled waveform base), and `AcousticSafe` (nominal VU metering).
- **Typography Voice:** System SF Pro for canonical UI chrome; `.monospacedDigit()` and `.design(.monospaced)` Dynamic Type scales for timecode counters, sample rates, and optical ruler ticks.
- **Iconography:** Bare SF Symbols at default weight inside navigation bars, toolbar menus, and Liquid Glass buttons; monochrome or subtle semantic tinting without rainbow badge soup.
- **Motion & Haptics:** Crisp `.snappy` springs for transport toggles and pin actions; tactile `.sensoryFeedback` on record start/stop, marker drops, and scrubber detents; complete `accessibilityReduceMotion` parity.
- **Copy Voice:** Calm, concise, verb-specific labels (`"Delete Recording"`, `"Discard Recording"`, `"Add Marker"`), direct empty states via `ContentUnavailableView`, and zero nagging tips or marketing taglines.

## Signature Moments (Budget: Max 2)
1. **Milled Precision Waveform Scrubber & Optical Time Ruler (`precision-waveform-scrubber`):** Owned by `Sources/Views/WaveformView.swift` (and live acoustic VU meter canvas in `Sources/Views/RecordingSheetView.swift`). High-precision `Canvas`-rendered waveform bars, calibrated optical time ruler, tactile needle playhead, and chapter markers.
2. **iOS 26 Liquid Glass Floating Transport Dock (`liquid-glass-transport-dock`):** Owned by `Sources/Views/ContentView.swift`. A floating `GlassEffectContainer` dock combining active tape playback controls (scrub progress, play/pause, ±15s skip, tap-to-open) with a calm, unmistakable Record trigger — zero glowing neon FABs or dark purple gradient bars.

## Explicit Native Contracts (Do Not Violate)
- Standard archive lists, detail metadata, and modal editors use canonical `NavigationStack`, `List(.insetGrouped)`, `Form`, and `.searchable` with untouched semantic surfaces (`Color(.systemGroupedBackground)`, `Color(.secondarySystemGroupedBackground)`).
- Modal sheets (`RecordingSheetView`, `TrimAndEditSheetView`) use canonical top-bar `.cancellationAction` / `.confirmationAction` toolbar items — never pinned bottom save bars or floating keyboard `"Done"` pills.
- Dirty modal forms enforce `.interactiveDismissDisabled` with explicit discard confirmation.
- Zero invented chrome: no hero gradient banners, no `"Offline Mode • Local Storage"` pills, no inline `"Pro Tip"` cards, no floating neon Record FABs, and no manual `Divider()` calls inside `List`.
- Continuous layout adaptivity across compact iPhone and iPad widths via `AnyLayout`, `ViewThatFits`, and adaptive grids — never `UIScreen.main` or `UIDevice` idiom branching.
