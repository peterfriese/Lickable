# `lickable typeset` — Dynamic Type, Font Voice & SF Symbol Harmony

Use `lickable typeset` to refine typography hierarchy, Dynamic Type scaling, readable line lengths, numeric stability, and SF Symbol optical harmony.

> **Authoritative Apple Resource Routing:**
> 1. Load `swiftui-specialist` (if installed).
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/typography.md`, `sf-symbols.md`.

---

## The 6 Typography & Symbol Craft Checks

### 1. Dynamic Type Compliance (`LK-S04`, `LK-S05`, `LK-T03`)
- Eliminate fixed `.font(.system(size:))` calls and unscaled `Font.custom(_:size:)` calls missing `relativeTo:`.
- Avoid `.caption2` on buttons, tabs, or primary metadata; prefer `.footnote` / `.caption` / `.subheadline`.
- Use `@ScaledMetric(relativeTo: .body)` for custom icon badges, spacing, or leading thumbnails that should scale proportionally with text.

### 2. Authored Typography Voice (Within Native Hierarchy)
- Pair Apple's Dynamic Type scale deliberately with `.fontDesign(.default | .serif | .rounded | .monospaced)` matching `BRAND.md` and any declared **Soul** (`scripts/lickable soul show <id>` → `typeset` guidance & `swiftui_defaults`):
  - `.serif` for editorial/reading titles (while keeping controls & forms in crisp SF Pro `.default`)
  - `.rounded` for friendly wellness/consumer metrics
  - `.monospaced` / `.monospacedDigit()` for code, timers, prices, and live metrics (`LK-T02`)
- Never mix >2 font families or >3 distinct font weights in one list row.

### 3. Clear Hierarchy Without Shouting
- Differentiate primary vs. secondary info through **size, weight, and semantic foreground (`.primary` vs. `.secondary`)** — avoid `.textCase(.uppercase)` on localized copy (`LK-M03`) or heavy tracked-out all-caps headers everywhere.
- Avoid rigid `.lineLimit(1)` on titles that clip awkwardly at AX2/AX3 Dynamic Type (`LK-X07`); allow natural 2-line wrapping or adaptive reflow.

### 4. Optical Line Lengths on Wide Canvases (`LK-D01`)
- On iPad Split View / regular width and unfolded iPhone Duo, constrain long-form reading or description blocks to ~60–75 characters (`.frame(maxWidth: 680)` centered) so lines remain effortless to scan.

### 5. SF Symbol Weight, Scale & Rendering Harmony
- Pair text and icons using `Label("...", systemImage: "...")` so symbol baseline, optical alignment, and Dynamic Type scaling track automatically.
- Use consistent rendering modes per screen (`.hierarchical` for calm tinted depth, `.monochrome` for crisp toolbars, `.palette` sparingly for semantic badges).
- Use bare symbols (never `*.circle` / `*.square`) inside toolbars and iOS 26+ Liquid Glass buttons (`LK-S07`).

### 6. Live AX2 / AX3 Verification
Inspect the target screen on Simulator at **Default (Large)** and **AX2 / AX3 (Accessibility Extra Large)** to confirm zero clipped titles, top-aligned multi-line rows (`LK-T01`), and clean vertical reflow.
