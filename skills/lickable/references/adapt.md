# `lickable adapt` — Continuous Resizability, iPad & Opt-In iPhone Duo Pass

Use `lickable adapt` to make a SwiftUI app adapt smoothly across **every** targeted window size and posture — compact iPhone, landscape, resizable iPad Split View / Stage Manager, and (when opted in) unfolded iPhone Duo — with zero device-idiom hacks.

> **Authoritative Apple Resource Routing:**
> 1. Load installed `app-resizability` (and `swiftui-iphone-duo` when `targets_iphone_duo: true` in `PRODUCT.md`).
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/layout.md`, `split-views.md`, `multitasking.md`.

---

## Core Principle: Measure the Container, Never the Device

An app window can change dimensions **continuously while running** (rotating, dragging iPad Stage Manager / Split View handles, scaling Dynamic Type, or folding/unfolding iPhone Duo). Static checks on hardware model or screen size are broken by definition.

---

## Audit & Refactor Checklist

### 1. Eradicate Legacy Shared-State Assumptions (`LK-S03`, `LK-S13`)
Run `scripts/lickable detect` and eliminate:
- `UIScreen.main.bounds` / `UIScreen.main.scale`
- `UIDevice.current.userInterfaceIdiom` (`.phone` vs `.pad` layout branching)
- `UIDevice.current.orientation` / `UIApplication.shared.statusBarOrientation` / `interfaceOrientation`
- Hardcoded bezel/notch/Dynamic Island/home-indicator constants (`.padding(.bottom, 34)`, `.offset(y: -47)`)

Replace with container-relative, reactive SwiftUI primitives:
- `@Environment(\.horizontalSizeClass)` & `@Environment(\.verticalSizeClass)`
- `@Environment(\.displayScale)` (for hairline widths instead of `UIScreen.main.scale`)
- `ViewThatFits`, `AnyLayout`, `GridItem(.adaptive(minimum: ...))`, `.containerRelativeFrame(...)`, and `onGeometryChange(for:of:action:)`

### 2. Continuous Width Reflow (Compact ↔ Regular — `LK-A01`, `LK-A02`)
- **Master-Detail:** Use `NavigationSplitView` for top-level list + detail hierarchies so compact widths push cleanly while regular widths display side-by-side columns automatically.
- **Adaptive Stacks (`AnyLayout`):** Replace `if horizontalSizeClass == .compact { VStack { ... } } else { HStack { ... } }` (which destroys child `@State` and causes jarring swaps on resize!) with:
  ```swift
  let layout = (horizontalSizeClass == .compact || dynamicTypeSize.isAccessibilitySize)
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
  layout { ... }
  ```
  Using `AnyLayout` preserves view identity and animates smoothly across resize transitions.
- **Adaptive Grids (`GridItem(.adaptive)`):** Replace hardcoded fixed-column `LazyVGrid` arrays with `GridItem(.adaptive(minimum: 160, maximum: 240))` so column counts expand naturally across widths.
- **Graceful Overflow (`ViewThatFits`):** Use `ViewThatFits(in: .horizontal)` for inline metadata clusters, action bars, or metric strips so they stay single-row when space permits and stack cleanly when narrow or at AX Dynamic Type.
- **Readable Line Lengths:** On regular-width canvases (iPad / unfolded Duo), avoid ultra-wide single-column prose lines (>75 characters wide) or stretched hero images. Constrain reading/editorial containers cleanly (e.g., `.frame(maxWidth: 680)` centered).

### 3. Opt-In iPhone Duo Craft (`LK-D01`, `LK-D02` — Only When Targeted)
Run this section **only** when `PRODUCT.md` sets `targets_iphone_duo: true` or a Duo target/runtime is present (consult `swiftui-iphone-duo` when installed):
- **State Continuity Across Fold/Unfold:** Unfolding from the cover display to the inner display must keep scroll position, active selection, sheet state, and text input intact — never resetting `NavigationPath` or recreating view models.
- **Duo-Specific Chrome (`ArrangementView`, `reservedRegions`, Vertical Bars):** Where the app uses Duo-native arrangements or vertical toolbars/tab bars, verify that floating glass controls, safe areas, and `reservedRegions` never overlap content or clip near the fold/edge.
- **Sheets & Popovers on Wide Canvas:** On regular-width unfolded Duo, ensure forms/pickers present at balanced modal widths rather than stretching awkwardly edge-to-edge.

### 4. Keyboard, Rotation & Landscape Ergonomics
- Verify every `Form` and detail screen scrolls cleanly in compact landscape and Split View with the software keyboard raised.
- Ensure primary content isn't trapped behind pinned chrome when vertical height is tight (`verticalSizeClass == .compact`).

---

## Live Verification Matrix

Capture side-by-side Simulator screenshots of each refactored screen across targeted form factors:
1. **Compact iPhone Portrait** (Light + Dark)
2. **Compact iPhone at AX2/AX3 Dynamic Type** (confirm `AnyLayout` / `ViewThatFits` switches to vertical stack cleanly without clipping)
3. **iPad Regular Width + 1/3 Split View** *(when `targets_ipad: true`)*
4. **Unfolded iPhone Duo + Live Fold/Resize Transition** *(when `targets_iphone_duo: true`)* — confirm scroll offset, active form draft, and selected tab survive resizing without jumping or resetting.
