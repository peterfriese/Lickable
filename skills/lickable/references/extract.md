# `lickable extract` — SwiftUI Design System & Token Extraction Pass

Use `lickable extract` when repeated inline modifiers, magic spacing constants, duplicated button styling, or scattered color literals have accumulated across views. Extract them into **idiomatic Apple primitives** — never a heavyweight web-style token framework that fights SwiftUI.

> **Authoritative Apple Resource Routing:**
> 1. Load `swiftui-specialist` (`Environment` & `@Entry` guidance) and `stratos-swiftui` (if installed).
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/color.md`, `typography.md`.

---

## Extraction Hierarchy (Apple-Native Primitives First)

### 1. Colors → `Assets.xcassets` Color Sets (`LK-S12`, `LK-C01`, `LK-C02`)
- Move repeated inline `Color(hex:)` / `Color(red:)` literals out of Swift code into named **Asset Catalog `.colorset`** entries (or replace them outright with semantic system colors like `Color(.secondarySystemGroupedBackground)`).
- Configure **Any Appearance**, **Dark Appearance**, and (where needed) **High Contrast** variants for every custom color set.
- Verify all color sets immediately with `scripts/lickable contrast "<project_root>"`.

### 2. Repeated Button / Label / Card Treatments → SwiftUI Style Protocols
- **Buttons:** Extract repeated button modifiers (`.padding`, `.background`, press scale/opacity, Reduce Motion check) into a reusable `ButtonStyle` (exposed via `extension ButtonStyle where Self == MyStyle`).
- **Labels:** Extract repeated icon+text spacing/alignment pairs into a `LabelStyle`.
- **Grouped Panels (Signature Moments only):** Extract into a `GroupBoxStyle` rather than wrapping every caller in nested `VStack` + `.background` + `.clipShape` boilerplate.

### 3. Repeated Modifier Chains → Focused `ViewModifier`s
- Only extract a `ViewModifier` when a cohesive visual or behavioral pattern repeats in **3+ places** (e.g., `.brandCardSurface()`, `.statusBadgeStyle(tone:)`).
- Keep call sites ergonomic with a concise `extension View` helper and sensible default parameters.

### 4. Shared Environment Values → `@Entry` Macro (Xcode 16+ / Swift 6)
- Replace verbose `EnvironmentKey` boilerplate with SwiftUI's `@Entry` macro inside `extension EnvironmentValues`:
  ```swift
  extension EnvironmentValues {
      @Entry var cardCornerRadius: CGFloat = 16
  }
  ```
- Avoid putting high-frequency mutable state or unstable closure defaults in `EnvironmentValues` (defer to `swiftui-specialist`).

### 5. Typography & Scaled Spacing → `@ScaledMetric` & Font Extensions
- Replace repeated `.font(.headline).fontDesign(.serif)` chains with semantic `Font` helpers (e.g., `Font.editorialTitle`) that always anchor to Dynamic Type text styles or `Font.custom(_:size:relativeTo:)`.
- Anchor any custom icon/thumbnail dimensions to `@ScaledMetric(relativeTo: .body)` where appropriate.

---

## Restraint Guardrail

- **Do not over-abstract standard SwiftUI:** Never wrap `Text`, `Button`, or `List` in custom `AppText` / `AppButton` / `AppList` classes that hide native modifiers, swipe actions, and Dynamic Type ergonomics.
- After extraction, sync `BRAND.md` (via `lickable document`) and run `scripts/lickable detect` + `scripts/lickable contrast` to confirm zero regressions.
