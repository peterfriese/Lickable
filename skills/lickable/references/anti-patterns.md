# SwiftUI Anti-Patterns & Canonical Apple Replacements

Use this catalog during `audit`, `critique`, `polish`, `glass`, `adapt`, and `harden` passes. Every entry maps directly to deterministic SwiftSyntax AST rules in `lickable detect` (grouped into composable **Licks**).

> **Apple Resource Routing:** Verify framework details against local Xcode `AdditionalDocumentation/*.md` and installed Apple skills first, then `developer.apple.com/tutorials/data/design/human-interface-guidelines/{topic}.md`.

---

## 1. Surfaces & Chrome (`core-ios`)

### 1.1 Hardcoded Page Grounds + Stripped List Backgrounds (`LK-S01`, `LK-S12`)
- **Anti-pattern:** Hardcoded hex/RGB `Color` literals applied to view surface modifiers (`.background`, `.listRowBackground`) behind a `List`/`Form` paired with `.scrollContentBackground(.hidden)`.
- **Why it fails:** Breaks Dark Mode, Elevated Dark in sheets/popovers, Increased Contrast, and edge sampling.
- **Canonical replacement:** Remove `.scrollContentBackground(.hidden)` and rely on `List { ... }.listStyle(.insetGrouped)` / `Form { ... }` semantic backgrounds (`Color(.systemGroupedBackground)` / `Color(.secondarySystemGroupedBackground)`). Reserve custom canvases strictly for documented `BRAND.md` Signature Moments.

### 1.2 `ScrollView` Card Stacks Replacing `List` / `Form` (`LK-S17`)
- **Anti-pattern:** `ScrollView { LazyVStack { ForEach(...) { CustomCard().background(.white, in: RoundedRectangle(cornerRadius: 16)) } } }` for standard data lists or settings.
- **Why it fails:** Loses native cell recycling, swipe actions, selection highlights, edit mode, inset separators, dynamic spacing, and VoiceOver list semantics.
- **Canonical replacement:** `List` with `.listStyle(.insetGrouped)` or `.plain`, or `Form` with `Section`s. For genuine multi-column cards, use `LazyVGrid(columns: [GridItem(.adaptive(minimum: ...))])`.

### 1.3 Manual `Divider()` Inside `List` (`LK-S18`)
- **Anti-pattern:** Adding explicit `Divider()` views between rows inside a `List`.
- **Why it fails:** Doubles up against `List`'s native inset separators and breaks spacing at Dynamic Type scales.
- **Canonical replacement:** Remove manual `Divider()` and use `List` sections or `.listRowSeparator(...)`.

### 1.4 `.buttonStyle(.plain)` Without Full Hit Shape (`LK-S06`)
- **Anti-pattern:** Wrapping rows or interactive containers in `Button { ... }.buttonStyle(.plain)` without `.contentShape(Rectangle())`.
- **Why it fails:** Strips standard list highlight feedback and shrinks tappable hit areas to non-transparent subviews.
- **Canonical replacement:** Inside `List`, prefer standard `Button` rows or `NavigationLink`; outside `List`, pair `.buttonStyle(.plain)` with `.contentShape(Rectangle())` and ≥44pt hit frames.

---

## 2. Controls & Branded Overrides (`core-ios`)

### 2.1 Custom-Styled Sign in with Apple Button (`LK-S19`)
- **Anti-pattern:** Hand-rolling a brand-colored `"Sign in with Apple"` `Button` with an Apple logo glyph.
- **Why it fails:** Violates Apple Sign in with Apple HIG and risks App Review rejection.
- **Canonical replacement:** `AuthenticationServices.SignInWithAppleButton` with `.signInWithAppleButtonStyle(.black)` / `.white` / `.whiteOutline` adapting to `colorScheme`.

### 2.2 Custom `matchedGeometryEffect` Segmented Pills (`LK-S14`)
- **Anti-pattern:** Rebuilding a segmented picker with `HStack`, `Capsule()`, and `@Namespace` + `.matchedGeometryEffect`.
- **Why it fails:** Misses native lens physics, drag-scrubbing selection, VoiceOver `adjustableAction` / tab traits, and Dynamic Type wrapping.
- **Canonical replacement:** `Picker("Filter", selection: $filter) { ... }.pickerStyle(.segmented)`.

### 2.3 `GeometryReader` Progress Bars (`LK-S15`)
- **Anti-pattern:** `GeometryReader { geo in RoundedRectangle(...).frame(width: geo.size.width * progress) }`.
- **Why it fails:** `GeometryReader` greedily expands vertically, corrupts intrinsic row height, and lacks native VoiceOver percentage announcements.
- **Canonical replacement:** `ProgressView(value: progress)` with `.tint(.accentColor)` (or `Gauge` with `.gaugeStyle(.linearCapacity)`).

### 2.4 Legacy UIKit Haptics (`LK-S09`)
- **Anti-pattern:** Manually instantiating `UIImpactFeedbackGenerator().impactOccurred()` / `UINotificationFeedbackGenerator()` inside SwiftUI action closures.
- **Why it fails:** Imperative, skips SwiftUI's declarative lifecycle, doesn't compose cleanly across Apple platforms.
- **Canonical replacement:** Declarative `.sensoryFeedback(.success, trigger: saveCount)` / `.sensoryFeedback(.impact(flexibility: .soft), trigger: selection)`.

---

## 3. Sheets, Toolbars & Keyboard Ergonomics (`core-ios`)

### 3.1 Floating Keyboard `"Done"` Pills (`LK-S02`)
- **Anti-pattern:** `ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focusedField = nil } }`.
- **Why it fails:** Collides with sheet edges, QuickType bars, and iOS 26+ Liquid Glass accessories while adding redundant chrome.
- **Canonical replacement:** Use `.scrollDismissesKeyboard(.interactively)`, `.submitLabel(.done)` / `.onSubmit`, and canonical top-bar Cancel/Save actions.

### 3.2 Pinned Bottom Save Bars Inside Sheets (`LK-S08`)
- **Anti-pattern:** `.safeAreaInset(edge: .bottom) { Button("Save") { ... } }` inside a `.sheet` / `.fullScreenCover` / modal `Form`. *(Note: `.safeAreaInset(edge: .bottom)` is completely canonical on main views for mini-players or persistent search accessories — only modal sheet save bars are flagged.)*
- **Why it fails:** Duplicates iOS's canonical sheet header pattern and steals vertical space when the keyboard rises.
- **Canonical replacement:** Place Cancel and Save/Done in the sheet's `NavigationStack` toolbar via `ToolbarItem(placement: .cancellationAction)` and `ToolbarItem(placement: .confirmationAction)`.

### 3.3 Missing Unsaved-Form Dismiss Guard & Vague Destructive Alerts (`LK-K01`, `LK-K02`)
- **Anti-pattern:** Modal editor sheets with `@State` draft fields lacking `.interactiveDismissDisabled`, or destructive `.alert`/`.confirmationDialog` actions missing `role: .destructive` or labeled `"OK"`/`"Yes"`.
- **Canonical replacement:** Track `hasUnsavedChanges`, attach `.interactiveDismissDisabled(hasUnsavedChanges)`, and use verb-specific destructive buttons (`Button("Delete Draft", role: .destructive)`).

---

## 4. Liquid Glass & Visual Surfaces (`liquid-glass`, auto-gated iOS 26+)

### 4.1 Pre-Enclosed SF Symbols Inside Toolbar or Glass Controls (`LK-S07`)
- **Anti-pattern:** `Image(systemName: "plus.circle.fill")` or `"xmark.circle"` inside a `.toolbar`, `ToolbarItem`, or `.glassEffect()` button. *(Using `checkmark.circle.fill` inside a list row or status footer is canonical and not flagged.)*
- **Canonical replacement:** Use bare glyph symbols (`"plus"`, `"xmark"`, `"ellipsis"`, `"checkmark"`) inside toolbar and circular glass controls.

### 4.2 Glass on Content, Stacked Materials, Missing `GlassEffectContainer`, Over-Tinting (`LK-G01`–`LK-G04`)
- **Anti-pattern:** `.glassEffect()` on `List` rows/content, stacking `.glassEffect()` with `.ultraThinMaterial`, adjacent floating glass controls missing `GlassEffectContainer`, or tinting every glass button prominently.
- **Canonical replacement:** Keep content on solid semantic surfaces; wrap adjacent floating glass controls in `GlassEffectContainer`; reserve tinted/`.glassProminent` glass for at most one primary call-to-action per viewport.

### 4.3 Hardcoded Bezel / Safe-Area Offsets (`LK-S13`)
- **Anti-pattern:** `.padding(.bottom, 34)`, `.offset(y: -47)`, or magic constants (`34`, `47`, `54`, `59`) for Dynamic Island / home-indicator clearance.
- **Canonical replacement:** Respect safe areas automatically and use `.safeAreaPadding(...)`.

---

## 5. Adaptivity & Resizability (`core-ios`, `iphone-duo`)

### 5.1 Legacy Shared-State Device Branching (`LK-S03`)
- **Anti-pattern:** `UIScreen.main.bounds`, `UIDevice.current.userInterfaceIdiom`, `UIDevice.current.orientation`, `statusBarOrientation`, `interfaceOrientation`.
- **Canonical replacement:** `@Environment(\.horizontalSizeClass)`, `@Environment(\.displayScale)`, `AnyLayout`, `ViewThatFits`, `GridItem(.adaptive(minimum:))`, `.containerRelativeFrame(...)`, and `onGeometryChange`.

### 5.2 State-Destroying Size-Class Swaps & Fixed-Column Grids (`LK-A01`, `LK-A02`)
- **Anti-pattern:** `if horizontalSizeClass == .compact { VStack { ... } } else { HStack { ... } }` (destroys child `@State` on resize/unfold), or `Array(repeating: GridItem(.flexible()), count: 2)` fixed grids.
- **Canonical replacement:** `AnyLayout` (`HStackLayout` ↔ `VStackLayout`) and `GridItem(.adaptive(minimum: ...))`.

---

## 6. Layout Stability, Typography & Accessibility (`core-ios`, `accessibility`)

### 6.1 Fixed Font Sizes, `.caption2`, Missing `.monospacedDigit()`, Centered Media Rows (`LK-S04`, `LK-S05`, `LK-T01`, `LK-T02`)
- **Anti-pattern:** `.font(.system(size: 13))`, `.font(.caption2)` on controls, live counters/timers without `.monospacedDigit()`, or default-centered `HStack` media rows with multi-line text.
- **Canonical replacement:** Semantic Dynamic Type styles (or `Font.custom(_:size:relativeTo:)`), `.monospacedDigit()` + `.contentTransition(.numericText())` on dynamic numbers, and `HStack(alignment: .top)` for multi-line media rows.

### 6.2 Unlabelled Icon Buttons, Sub-44pt Targets, Missing `Reduce Motion`, Unframed `AsyncImage` (`LK-X01`–`LK-X04`)
- **Anti-pattern:** Icon-only `Button { ... } label: { Image(systemName: ...) }` without `Label`/`.accessibilityLabel`, explicit `<44pt` button frames, spatial transitions without `@Environment(\.accessibilityReduceMotion)`, or `AsyncImage` jumping from `0×0` on load.
- **Canonical replacement:** `Label("Add", systemImage: "plus")`, ≥44×44pt hit frames, `reduceMotion` cross-dissolve fallback, and fixed aspect/frame placeholders on `AsyncImage`.

---

## 7. SwiftUI Identity & Motion Pitfalls (`core-ios`, `liquid-glass`)

- **Index-Keyed `ForEach` / Unstable `id: \.self` / `AnyView` in Lists (`LK-S11`, `LK-P02`, `LK-P03`):** Conform models to `Identifiable` with stable persistent IDs; avoid `AnyView` inside `List`/`ForEach`.
- **Bare Implicit `.animation(_:)` (`LK-P01`):** Always scope `.animation(.snappy, value: state)` or use `withAnimation`.
- **Legacy `AnimatablePair` on iOS 26+ (`LK-S10`):** Prefer `@Animatable` macro on iOS 26+ targets (auto-gated by deployment target).

---

## 8. Restraint Violations (`restraint`)

- **Inline Dismissible `"Tip: … Got it"` Footers (`LK-R01`):** Delete; let standard Apple gestures speak or use `TipKit` sparingly when genuinely needed.
- **Global `Offline` Toolbar Badges on Offline-First Apps (`LK-R02`):** Active only when `PRODUCT.md` declares `offline_posture: offline-first`. Keep offline-first bars quiet and surface errors only when an explicit online action fails.
