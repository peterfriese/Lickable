# Canonical iOS First & Restraint (Lickable Floor)

These cross-cutting guardrails apply whenever authoring, reviewing, or refactoring native Apple / SwiftUI UI code. Load the `lickable` skill for structured passes (`init`, `audit`, `critique`, `polish`, `glass`, `adapt`, `feel`, `harden`, `compare`).

## 1. Native Floor Before Custom Chrome

- Prefer canonical SwiftUI structure (`NavigationStack`, `NavigationSplitView`, `TabView`, `List(.insetGrouped)`, `Form`, `Section`, `Picker(.segmented)`, `ProgressView`, `SignInWithAppleButton`, `.confirmationDialog`, `.alert`) over custom `ScrollView` card stacks or hand-rolled controls.
- Use semantic system surfaces and colors (`Color(.systemBackground)`, `Color(.secondarySystemGroupedBackground)`, `.primary`, `.secondary`, `.tint`) — never hardcode hex page grounds or strip grouped list surfaces with `.scrollContentBackground(.hidden)` unless a documented `BRAND.md` signature moment requires it.
- Express brand identity where Apple leaves space: accent color, typography voice, iconography, tactile haptics (`.sensoryFeedback`), spring physics, empty states (`ContentUnavailableView`), and 1–2 intentional signature moments.

## 2. Restraint Over Invented Chrome

- Never add unrequested chrome to chase generic UX checklists: no inline `"Tip: … Got it"` list footers, no global `Offline` toolbar banners on offline-first screens, no floating `ToolbarItemGroup(placement: .keyboard)` `"Done"` pills that collide on iOS 26/27, no pinned bottom save bars inside sheets (use canonical top-bar cancel/confirm toolbar actions).
- Use Apple's own iOS 27 apps (Books, Notes, Mail, Reminders, Music) as the restraint bar: if Apple would leave it quiet, leave it quiet.

## 3. Adaptive, Accessible, Zero-Jump

- Size layouts continuously (`AnyLayout`, `ViewThatFits`, `GridItem(.adaptive)`, `horizontalSizeClass`, container geometry) — never branch on `UIScreen.main`, `UIDevice.current.userInterfaceIdiom`, or `interfaceOrientation`.
- Avoid fixed font sizes (`.system(size:)`), `.caption2` for primary controls, sub-44pt hit targets, and pre-enclosed SF Symbols (`*.circle` / `*.square`) inside glass or circular buttons.
- Preserve state stability: guard dirty sheets with `.interactiveDismissDisabled`, ensure Undo restores full state, and eliminate layout jumps on state toggles.

## 4. Cooperate & Remediate in Phases

- Defer framework/API specifics to installed Apple skills (`swiftui-whats-new-27`, `swiftui-iphone-duo`, `swiftui-liquid-glass`, `swiftui-specialist`, `app-resizability`).
- Remediate one screen or flow at a time and verify live on iOS Simulators (compact iPhone + unfolded iPhone Duo; Light, Dark, AX Dynamic Type) — never via web tooling or bulk cross-repo sweeps.
