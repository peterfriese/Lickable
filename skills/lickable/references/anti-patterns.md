# SwiftUI Anti-Patterns & Canonical iOS 26/27 Replacements

Use this catalog during `audit`, `critique`, `polish`, `glass`, `adapt`, and `harden` passes. Every entry below represents a real failure mode observed when web-first habits or outdated SwiftUI patterns leak into native iOS 26/27 apps.

---

## 1. Surfaces & Chrome

### 1.1 Hardcoded Page Grounds + Stripped List Backgrounds
- **Anti-pattern:** `Color(hex: "#F8F5F0")` or `Color(red: 0.97, ...)` behind a `List`/`Form` paired with `.scrollContentBackground(.hidden)`.
- **Why it fails:** Breaks Dark Mode, Elevated Dark in sheets/popovers, Increased Contrast, and Liquid Glass edge sampling.
- **Canonical replacement:** Remove `.scrollContentBackground(.hidden)` and rely on `List { ... }.listStyle(.insetGrouped)` / `Form { ... }` semantic backgrounds (`Color(.systemGroupedBackground)` / `Color(.secondarySystemGroupedBackground)`). Reserve custom canvases strictly for documented `BRAND.md` Signature Moments.

### 1.2 `ScrollView` Card Stacks Replacing `List` / `Form`
- **Anti-pattern:** `ScrollView { LazyVStack { ForEach(...) { CustomCard().background(.white, in: RoundedRectangle(cornerRadius: 16)) } } }` for standard data lists or settings.
- **Why it fails:** Loses native cell recycling optimizations, swipe actions, selection highlights, edit mode, inset separators, dynamic spacing, and VoiceOver list semantics.
- **Canonical replacement:** `List` with `.listStyle(.insetGrouped)` or `.plain`, or `Form` with `Section`s. If you genuinely need cards in a multi-column grid, use `LazyVGrid(columns: [GridItem(.adaptive(minimum: ...))])` — not a single-column fake `List`.

### 1.3 Custom Row Selection Highlights & `.buttonStyle(.plain)` in Lists
- **Anti-pattern:** Painting a custom tinted/reddish background on selected rows, or wrapping list rows in `Button { ... }.buttonStyle(.plain)` without preserving full-row tap/highlight behavior.
- **Why it fails:** Custom selection colors clash with system tint and Dark Mode; `.buttonStyle(.plain)` often strips standard row highlight feedback and shrinks hit targets to text bounds unless `.contentShape(Rectangle())` is set.
- **Canonical replacement:** Use `NavigationLink` or `List(selection:)` with system row highlighting, or standard `Button` rows inside `List` (which SwiftUI automatically styles as full-width interactive cells with native highlight states).

---

## 2. Controls & Branded Overrides

### 2.1 Custom-Styled Sign in with Apple Button
- **Anti-pattern:** Hand-rolling an orange/brand-colored `"Sign in with Apple"` `Button` with an Apple logo glyph.
- **Why it fails:** Violates Apple Sign in with Apple HIG and risks App Review rejection.
- **Canonical replacement:** `AuthenticationServices.SignInWithAppleButton` with `.signInWithAppleButtonStyle(.black)` / `.white` / `.whiteOutline` adapting to `colorScheme`.

### 2.2 Custom `matchedGeometryEffect` Segmented Pills
- **Anti-pattern:** Rebuilding a segmented picker with `HStack`, `Capsule()`, and `@Namespace` + `.matchedGeometryEffect`.
- **Why it fails:** Misses iOS 26/27 Liquid Glass lens physics, drag-scrubbing selection, VoiceOver `adjustableAction` / tab traits, and Dynamic Type wrapping.
- **Canonical replacement:** `Picker("Filter", selection: $filter) { ... }.pickerStyle(.segmented)`.

### 2.3 `GeometryReader` Progress Bars
- **Anti-pattern:** `GeometryReader { geo in RoundedRectangle(...).frame(width: geo.size.width * progress) }`.
- **Why it fails:** `GeometryReader` greedily expands vertically, corrupts intrinsic height inside lists/cards, and lacks native VoiceOver percentage announcements.
- **Canonical replacement:** `ProgressView(value: progress)` with `.tint(.accentColor)` (or `.gaugeStyle(.linearCapacity)` with `Gauge`).

### 2.4 Legacy UIKit Haptics (`UINotificationFeedbackGenerator` / `UIImpactFeedbackGenerator`)
- **Anti-pattern:** Manually instantiating `UIImpactFeedbackGenerator().impactOccurred()` inside SwiftUI button closures.
- **Why it fails:** Imperative, skips SwiftUI's declarative lifecycle, doesn't compose cleanly across Apple platforms.
- **Canonical replacement:** Declarative `.sensoryFeedback(.success, trigger: saveCount)` / `.sensoryFeedback(.impact(flexibility: .soft), trigger: selection)`.

---

## 3. Sheets, Toolbars & Keyboard Ergonomics (iOS 26/27)

### 3.1 Floating Keyboard `"Done"` Pills
- **Anti-pattern:** `ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { focusedField = nil } }`.
- **Why it fails:** On iOS 26/27, floating keyboard toolbars frequently collide with Liquid Glass accessories, sheet edges, or QuickType bars — and add redundant chrome when native dismissal already exists.
- **Canonical replacement:** Use `.scrollDismissesKeyboard(.interactively)` on `Form`/`List`/`ScrollView`, `.submitLabel(.done)` / `.onSubmit` on text fields, and canonical top-bar Cancel/Save actions. Only add a keyboard toolbar when numeric/decimal pads genuinely lack a Return key AND no top-bar commit button is reachable.

### 3.2 Pinned Bottom Save Bars Inside Sheets
- **Anti-pattern:** `.safeAreaInset(edge: .bottom) { Button("Save") { ... }.buttonStyle(.borderedProminent).controlSize(.large) }` inside a modal `Form` sheet.
- **Why it fails:** Duplicates iOS's canonical sheet header pattern, steals vertical space when the keyboard rises, and clashes with Liquid Glass bottom margins.
- **Canonical replacement:** Put Cancel and Save/Done in the sheet's `NavigationStack` toolbar using `ToolbarItem(placement: .cancellationAction)` and `ToolbarItem(placement: .confirmationAction)` (which iOS 26/27 automatically renders with crisp Liquid Glass circular/prominent styling).

### 3.3 Missing Unsaved-Form Dismiss Guard
- **Anti-pattern:** A modal editor sheet with editable fields that silently discards edits on swipe-down.
- **Why it fails:** Accidental swipe-down loses user work with no recovery.
- **Canonical replacement:** Track `hasUnsavedChanges`, attach `.interactiveDismissDisabled(hasUnsavedChanges)`, and present a `.confirmationDialog("Discard changes?", ...)` on Cancel when dirty.

---

## 4. Liquid Glass & Visual Surfaces (iOS 26/27)

### 4.1 Pre-Enclosed SF Symbols Inside Glass or Circular Buttons
- **Anti-pattern:** `Image(systemName: "plus.circle.fill")` or `"xmark.circle"` or `"ellipsis.circle"` inside a toolbar item or `.glassEffect()` circular button.
- **Why it fails:** Double-encapsulation (a circle inside a glass circle) looks muddy and breaks optical balance.
- **Canonical replacement:** Use bare glyph symbols (`"plus"`, `"xmark"`, `"ellipsis"`, `"checkmark"`) and let the native toolbar or Liquid Glass container supply the optical boundary.

### 4.2 Stacked Custom Blur / Glass Overlays
- **Anti-pattern:** Applying `.glassEffect()` directly onto list rows/content cells, stacking `.glassEffect()` over `.ultraThinMaterial`, or nesting multiple glass containers without `GlassEffectContainer`.
- **Why it fails:** Creates noisy refraction artifacts, hurts legibility, and degrades scrolling frame rates.
- **Canonical replacement:** Reserve Liquid Glass for floating navigation/control layers above content. Group adjacent floating glass controls inside a single `GlassEffectContainer` so they sample and morph cohesively. Defer exact API usage to `swiftui-liquid-glass` when installed.

### 4.3 Low-Contrast Translucent Controls Over Dark Media Backdrops
- **Anti-pattern:** Faint semi-transparent pills or tiny icon buttons floating over book covers, album art, video frames, or dark photography.
- **Why it fails:** Fails WCAG contrast on variable imagery and feels fiddly to tap.
- **Canonical replacement:** Use flat ≥44×44pt controls with guaranteed contrast (subtle bottom/top linear scrim where needed, crisp `.white` foreground on dark media or `.regularMaterial`/adaptive Liquid Glass with verified ≥4.5:1 text / ≥3:1 icon contrast across bright and dark imagery).

### 4.4 Hardcoded Bezel, Home-Indicator, or Toast Offsets
- **Anti-pattern:** `.padding(.bottom, 34)`, `.offset(y: -47)`, or magic constants for Dynamic Island / tab bar clearance.
- **Why it fails:** Breaks immediately on iPhone Duo, iPad, Dynamic Island variants, and Accessibility scaling.
- **Canonical replacement:** Respect safe areas automatically and use `.safeAreaPadding(...)` or `.safeAreaInset(...)` only when genuinely overlaying persistent chrome.

---

## 5. Adaptivity & iPhone Duo

### 5.1 Legacy Shared-State Device Branching
- **Anti-pattern:** `UIScreen.main.bounds`, `UIDevice.current.userInterfaceIdiom == .pad`, `UIDevice.current.orientation`, `UIApplication.shared.statusBarOrientation`, or `interfaceOrientation`.
- **Why it fails:** Breaks on resizable iPad windows, Stage Manager, Split View, and unfolding iPhone Duo transitions where the app's window size changes continuously without changing device idiom.
- **Canonical replacement:** Use `@Environment(\.horizontalSizeClass)`, `@Environment(\.verticalSizeClass)`, `AnyLayout`, `ViewThatFits`, `GridItem(.adaptive(minimum:))`, `.containerRelativeFrame(...)`, and `GeometryReader` / `onGeometryChange` scoped strictly to the container (and `ArrangementView` / `reservedRegions` for iPhone Duo via `swiftui-iphone-duo` when installed).

### 5.2 Hard-Coded 2-Column Splits That Break When Folded
- **Anti-pattern:** Fixed `HStack` side-by-side panels that crush text on a compact iPhone or folded Duo screen.
- **Canonical replacement:** `NavigationSplitView` for master-detail, or `AnyLayout` switching between `HStackLayout` and `VStackLayout` based on container width / `horizontalSizeClass` and `dynamicTypeSize.isAccessibilitySize`.

---

## 6. Layout Stability, Typography & Accessibility

### 6.1 Zero-Jump State Transitions Violated
- **Anti-pattern:** Toggling state text (e.g., `"Time only"` ↔ `"+42 pages"`, or showing/hiding an optional badge) causing sibling views or header curtains to jump horizontally/vertically.
- **Why it fails:** Makes interactive surfaces feel brittle and twitchy.
- **Canonical replacement:** Use `.monospacedDigit()` + `.contentTransition(.numericText())` for dynamic numbers, reserve stable geometry via `ViewThatFits` or hidden sizing placeholders (`ZStack` with widest label `.hidden()`), and anchor collapsible sections with deterministic heights or smooth matched transitions.

### 6.2 Vertically Centered Multi-Line List Rows & Crowded Trailing Badges
- **Anti-pattern:** Center-aligning thumbnails/icons on multi-line list rows, or squeezing status pills onto the trailing edge of the title line where they truncate titles at Large/AX Dynamic Type.
- **Why it fails:** Titles clip to `"The Great Ga..."` and thumbnails drift awkwardly as lines wrap.
- **Canonical replacement:** Top-align row media with the title (`HStack(alignment: .top)`), place status pills cleanly on a bottom metadata row (or wrap via `ViewThatFits` / `AnyLayout` at `isAccessibilitySize`), and ensure solid WCAG AA status badge contrast (≥4.5:1 text contrast — avoid pale pastel text on pale pastel tint).

### 6.3 Fixed Font Sizes & `.caption2` for Interactive / Key Copy
- **Anti-pattern:** `.font(.system(size: 13))` or `.font(.caption2)` on buttons, controls, or key status labels.
- **Why it fails:** `.system(size:)` ignores Dynamic Type completely; `.caption2` starts at 11pt and becomes illegible or cramped.
- **Canonical replacement:** Use semantic Dynamic Type text styles (`.body`, `.headline`, `.subheadline`, `.callout`, `.footnote`, `.caption`), or `Font.custom(_:size:relativeTo:)` / `@ScaledMetric` for custom scales.

### 6.4 Sub-44pt Hit Targets & Broken VoiceOver Grouping
- **Anti-pattern:** 24×24pt icon buttons with no padding, unlabelled icon-only `Button`s, or cards that read 6 fragmented child elements to VoiceOver.
- **Canonical replacement:** Guarantee ≥44×44pt hit area (`.frame(minWidth: 44, minHeight: 44)` + `.contentShape(Rectangle())`), supply `Label("Add", systemImage: "plus")` (or explicit `.accessibilityLabel`), and group composite cards with `.accessibilityElement(children: .combine)` plus `.accessibilityAction` for secondary actions.

---

## 7. SwiftUI Identity & Animation Pitfalls

### 7.1 Index-Keyed `ForEach` (`Array(...enumerated())` or `id: \.self`)
- **Anti-pattern:** `ForEach(Array(items.enumerated()), id: \.offset)` or `ForEach(mutableModels, id: \.self)`.
- **Why it fails:** Breaks row insertion/deletion animations, causes state bleed across rows, and triggers unnecessary full-list diffs.
- **Canonical replacement:** Conform models to `Identifiable` with a stable persistent `id` and use `ForEach(items)`.

### 7.2 Legacy `AnimatablePair` Chains Instead of `@Animatable`
- **Anti-pattern:** Deeply nested `AnimatablePair<CGFloat, AnimatablePair<CGFloat, ...>>` on iOS 26/27 targets.
- **Why it fails:** Verbose, error-prone boilerplate superseded by SwiftUI's `@Animatable` macro.
- **Canonical replacement:** Use `@Animatable` (with `@AnimatableIgnored` on non-interpolated properties); consult `swiftui-specialist` when installed.

---

## 8. Restraint Violations (Invented Chrome)

- **Inline `"Tip: … Got it"` list footers** → Remove; let native affordances speak for themselves.
- **Global `Offline` toolbar badges on offline-first apps** → Remove; keep the bar quiet and surface network errors only when an explicit online action fails.
- **Redundant edit/done/help icons** → Consolidate into standard menus (`ToolbarItem` with `Menu`) or remove entirely.
- **Duplicate section titles & redundant row borders** → Let `List(.insetGrouped)` / `Form` carry the visual grouping.
