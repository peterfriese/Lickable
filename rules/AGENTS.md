# Canonical iOS First & Restraint (Lickable Floor)

These cross-cutting guardrails apply whenever authoring, reviewing, or refactoring native Apple / SwiftUI UI code. Load the `lickable` skill for structured passes (`init`, `doctor`, `audit`, `critique`, `polish`, `glass`, `adapt`, `feel`, `harden`, `compare`).

## 1. Native Floor Before Custom Chrome

- Prefer canonical SwiftUI structure (`NavigationStack`, `NavigationSplitView`, `TabView`, `List(.insetGrouped)`, `Form`, `Section`, `Picker(.segmented)`, `ProgressView`, `SignInWithAppleButton`, `.confirmationDialog`, `.alert`) over custom `ScrollView` card stacks or hand-rolled controls.
- Use semantic system surfaces and colors (`Color(.systemBackground)`, `Color(.secondarySystemGroupedBackground)`, `.primary`, `.secondary`, `.tint`) — never hardcode hex page grounds or strip grouped list surfaces with `.scrollContentBackground(.hidden)` unless a documented `BRAND.md` signature moment requires it.
- Express brand identity where Apple leaves space: accent color, typography voice, iconography, tactile haptics (`.sensoryFeedback`), spring physics, empty states (`ContentUnavailableView`), and 1–2 intentional signature moments.

## 2. Restraint Over Invented Chrome

- Never add unrequested chrome to chase generic UX checklists: no inline `"Tip: … Got it"` list footers (use `TipKit` only when genuinely needed), no persistent global `Offline` toolbar banners on offline-first screens (check `PRODUCT.md` `offline_posture`), no floating `ToolbarItemGroup(placement: .keyboard)` `"Done"` pills when native dismissal applies, and no pinned bottom save bars inside sheets (use canonical top-bar `.cancellationAction`/`.confirmationAction` toolbar actions).
- Use Apple's own flagship apps (Books, Notes, Mail, Reminders, Music) as the restraint bar: if Apple would leave it quiet, leave it quiet.

## 3. Deployment-Aware, Adaptive & Accessible

- Apply the native craft floor from iOS 17/18+ upward; apply Liquid Glass rules (`.glassEffect`, `GlassEffectContainer`, bare SF Symbols inside glass controls) when the project targets iOS 26+.
- Size layouts continuously (`AnyLayout`, `ViewThatFits`, `GridItem(.adaptive)`, `horizontalSizeClass`, container geometry) — never branch on `UIScreen.main`, `UIDevice.current.userInterfaceIdiom`, or `interfaceOrientation`.
- Avoid fixed font sizes (`.system(size:)`), `.caption2` for primary controls, sub-44pt hit targets, and pre-enclosed SF Symbols (`*.circle` / `*.square`) inside toolbar or circular glass buttons.
- Preserve state stability: guard dirty sheets with `.interactiveDismissDisabled`, ensure Undo restores full state, and eliminate layout jumps on state toggles.

## 4. Cooperate, Route Authoritatively & Remediate in Phases

- Defer framework/API specifics to local Xcode `AdditionalDocumentation`, installed Apple skills (`swiftui-specialist`, `swiftui-whats-new-27`, `swiftui-liquid-glass`, `swiftui-iphone-duo`, `app-resizability`), and Apple's `.md` HIG/API endpoints.
- Remediate one screen or flow at a time and verify live on iOS Simulators (compact iPhone in Light, Dark, Elevated Dark, AX Dynamic Type; plus iPad Split View or unfolded iPhone Duo when targeted).
