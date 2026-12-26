# `lickable glass` — iOS 26/27 Liquid Glass & Materials Pass

Use `lickable glass` to audit and refine Liquid Glass, material elevation, translucent overlays, and media backdrops on iOS 26/27.

> **Cross-Skill Cooperation:** If the `swiftui-liquid-glass` skill is installed, load it first for exact iOS 26/27 modifier signatures (`glassEffect`, `GlassEffectContainer`, `glassEffectID`, interactive morphing). Lickable complements it with cross-cutting visual restraint, contrast verification, and live Simulator checks.

---

## Core Mental Model: Glass Is the Control Layer, Never the Content Layer

Liquid Glass creates a distinct optical layer that **floats above scrolling content** (tab bars, toolbars, floating action clusters, playback accessories, popovers). Content itself (list rows, cards, reading text, form sections) sits on **solid semantic surfaces** so glass has clean, legible contrast to refract against.

---

## Audit & Refinement Checklist

### 1. Layer Separation (No Glass-on-Content)
- **Check:** Are any `List` rows, `Form` sections, or scrolling content cards wrapped in `.glassEffect()` or custom blur stacks?
- **Fix:** Restore solid semantic surfaces (`Color(.secondarySystemGroupedBackground)`, `Color(.systemBackground)`) for content; reserve `.glassEffect()` strictly for floating chrome above content.
- **Check:** Are any custom blur stacks (`.ultraThinMaterial` + `.overlay(Color.white.opacity(...))` + shadow) mimicking iOS 26/27 glass manually?
- **Fix:** Replace hand-rolled blur stacks with native Liquid Glass controls (`ToolbarItem`, `.buttonStyle(.glass)` / `.glassProminent`, or `.glassEffect(...)`).

### 2. `GlassEffectContainer` Grouping & Morphing
- **Check:** Are multiple adjacent floating glass buttons or segmented accessories rendered independently without a shared container?
- **Fix:** Wrap sibling floating glass controls inside a single `GlassEffectContainer(spacing: ...)` so they sample cleanly, avoid conflicting specular edges, and morph smoothly when controls expand/collapse.
- **Check:** Avoid nesting glass inside glass (e.g., a `.glassEffect()` pill placed inside a toolbar or sheet header that already provides a glass capsule).

### 3. Bare SF Symbols Inside Glass Controls
- **Check:** Scan toolbar buttons and floating glass controls for pre-enclosed SF Symbols (`*.circle`, `*.circle.fill`, `*.square`, `*.square.fill`).
- **Fix:** Replace with bare glyphs (`"plus"`, `"xmark"`, `"ellipsis"`, `"checkmark"`, `"line.3.horizontal.decrease"`, `"square.and.arrow.up"`). The Liquid Glass capsule/circle already supplies the optical container — double circles look heavy and un-Apple.

### 4. Tinting Restraint
- **Check:** Is every glass button tinted with brand accent color?
- **Fix:** Keep secondary glass controls **clear/neutral** so they refract naturally. Reserve tinted / `.glassProminent` glass strictly for **one primary call-to-action** per viewport (e.g., confirmation checkmark in a sheet toolbar, primary play/add button).

### 5. Flat ≥44×44pt Controls on Dark Media Backdrops
- **Check:** Inspect screens with dark photography, book covers, album artwork, or video backdrops.
- **Fix:** Do not float faint, low-contrast translucent outlines over busy imagery. Use either:
  - A subtle edge linear scrim (`LinearGradient` from `Color.black.opacity(0.45)` → `.clear`) behind crisp white `.primary` flat ≥44×44pt controls, **or**
  - Standard system glass controls verified against both bright-white and pitch-black sample artwork.

### 6. Scroll Edge Clarity & Sheet Elevation
- **Check:** Does scrolling content pass cleanly beneath floating toolbars and tab bars without colliding with custom headers or `.scrollContentBackground(.hidden)` artifacts?
- **Fix:** Let SwiftUI's automatic scroll edge effects work naturally; remove manual top/bottom blur rectangles and hardcoded safe-area padding hacks.
- **Check Elevated Dark:** Open presented `.sheet` and `.popover` surfaces in Dark Mode and confirm they step up cleanly to elevated dark surfaces with legible glass toolbar buttons.

### 7. Accessibility Parity (`Reduce Transparency` & `Increase Contrast`)
- Verify on Simulator with **Reduce Transparency** and **Increase Contrast** toggled (or check semantic APIs):
  - Native `.glassEffect()` and semantic materials degrade automatically to high-contrast opaque fills.
  - Any custom tint or scrim layered over glass must still maintain ≥4.5:1 text / ≥3:1 icon contrast when transparency is reduced.

---

## Live Verification

Capture screenshots of every modified screen in:
1. **Light Mode** (scrolled both to top and mid-scroll so content passes under glass chrome)
2. **Dark Mode** (top + mid-scroll)
3. **Elevated Dark** (any presented sheet/popover)
4. **Bright + Dark Media Sample** (if the screen displays covers/photos under controls)
