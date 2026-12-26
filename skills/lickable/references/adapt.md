# `lickable adapt` — Continuous Resizability, iPhone Duo & iPad Pass

Use `lickable adapt` to make a SwiftUI app adapt smoothly across **every** window size and fold posture — from compact iPhone to unfolded iPhone Duo to resizable iPad Split View / Stage Manager — with zero device-idiom hacks.

> **Cross-Skill Cooperation:** If `app-resizability` or `swiftui-iphone-duo` are installed, load them alongside this playbook for authoritative API guidance (including `ArrangementView`, `reservedRegions`, vertical bars, and scene lifecycle modernization).

---

## Core Principle: Measure the Container, Never the Device

An app on iOS 26/27 + iPhone Duo + iPadOS can change window dimensions **continuously while running** (unfolding/folding iPhone Duo, dragging Stage Manager handles, rotating, toggling Split View). Static checks on hardware model or screen size are broken by definition.

---

## Audit & Refactor Checklist

### 1. Eradicate Legacy Shared-State Assumptions
Search for (or run `swiftui-audit-scan.sh`) and eliminate:
- `UIScreen.main.bounds` / `UIScreen.main.scale`
- `UIDevice.current.userInterfaceIdiom` (`.phone` vs `.pad` layout branching)
- `UIDevice.current.orientation` / `UIApplication.shared.statusBarOrientation` / `interfaceOrientation`
- Hardcoded bezel/notch/Dynamic Island/home-indicator constants (`.padding(.bottom, 34)`, `.offset(y: -47)`)

Replace with container-relative, reactive SwiftUI primitives:
- `@Environment(\.horizontalSizeClass)` & `@Environment(\.verticalSizeClass)`
- `@Environment(\.displayScale)` (for hairline widths instead of `UIScreen.main.scale`)
- `ViewThatFits`, `AnyLayout`, `GridItem(.adaptive(minimum: ...))`, `.containerRelativeFrame(...)`, and `onGeometryChange(for:of:action:)`

### 2. Continuous Width Reflow (Compact ↔ Regular)
- **Master-Detail:** Use `NavigationSplitView` for top-level list + detail hierarchies so compact iPhone pushes cleanly while unfolded iPhone Duo and iPad display side-by-side columns automatically.
- **Adaptive Stacks (`AnyLayout`):** Replace `if isCompact { VStack { ... } } else { HStack { ... } }` (which destroys child `@State` and causes jarring swaps on resize!) with:
  ```swift
  let layout = (horizontalSizeClass == .compact || dynamicTypeSize.isAccessibilitySize)
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
  layout { ... }
  ```
  Using `AnyLayout` preserves view identity and animates smoothly across fold/unfold transitions.
- **Adaptive Grids (`GridItem(.adaptive)`):** Replace hardcoded 2-column or 3-column `LazyVGrid` arrays with `GridItem(.adaptive(minimum: 160, maximum: 240))` so column counts expand naturally from compact iPhone → unfolded Duo → iPad full screen.
- **Graceful Overflow (`ViewThatFits`):** Use `ViewThatFits(in: .horizontal)` for inline metadata clusters, action bars, or stats strips so they stay single-row when space permits and stack cleanly when narrow or at AX Dynamic Type.

### 3. iPhone Duo Craft (Folded ↔ Unfolded Continuity)
When targeting iPhone Duo (consult `swiftui-iphone-duo` when installed):
- **State Continuity Across Fold/Unfold:** Unfolding from the cover display to the inner display must keep scroll position, active selection, sheet state, and text input intact — never resetting `NavigationPath` or recreating view models.
- **Inner Display Proportions:** Avoid ultra-wide single-column prose lines (>75 characters wide) or stretched full-width hero images on the squarer unfolded canvas. Use readable content widths (`.frame(maxWidth: 680)` centered in reading/detail views, or two-column editorial/split layouts).
- **Duo-Specific Chrome (`ArrangementView`, `reservedRegions`, Vertical Bars):** Where the app uses Duo-native arrangements or vertical toolbars/tab bars, verify that floating glass controls, safe areas, and `reservedRegions` never overlap content or clip near the fold/edge.
- **Sheets & Popovers on Wide Canvas:** On regular-width unfolded Duo and iPad, ensure forms/pickers present cleanly at balanced modal widths (not awkwardly stretched edge-to-edge or clipped vertically).

### 4. Keyboard, Rotation & Landscape Ergonomics
- Verify every `Form` and detail screen scrolls cleanly in compact landscape and Split View with the software keyboard raised.
- Ensure primary content isn't trapped behind pinned chrome when vertical height is tight (`verticalSizeClass == .compact`).

---

## Live Verification Matrix

Capture side-by-side Simulator screenshots of each refactored screen on:
1. **Compact iPhone Portrait** (Light + Dark)
2. **Unfolded iPhone Duo** (or iPad regular width + 1/3 Split View if Duo simulator isn't booted)
3. **Compact iPhone at AX2/AX3 Dynamic Type** (confirm `AnyLayout` / `ViewThatFits` switches to vertical stack cleanly without clipping)
4. **Live Fold/Resize Transition:** Verify view state (scroll offset, active form draft, selected tab) survives resizing without jumping or resetting.
