# Cupertino Craft Principles

Lickable's design foundation is the **Cupertino Craft Floor**: every native Apple app starts from an unmistakably canonical baseline, then earns its personality through deliberate restraint and craft — never by fighting the platform.

---

## 1. Native Floor, Authored Identity

Think of an Apple app as two layers:

### Layer A — The Native Floor (Non-Negotiable Structure)
Apple's HIG and SwiftUI already solve the structural grammar users have built muscle memory around for over a decade. Respect them completely:
- **Navigation:** `NavigationStack`, `NavigationSplitView`, `TabView` (with iOS 26/27 Liquid Glass floating tab bar & `.tabBarMinimizeBehavior` where appropriate), native large-to-inline navigation titles, native back gestures.
- **Collections & Forms:** `List(.insetGrouped)` / `List(.plain)` and `Form` with real `Section` headers/footers, native swipe actions, native selection, native edit mode, and `.searchable`.
- **Modality:** `.sheet`, `.inspector`, `.popover`, `.confirmationDialog`, `.alert` with canonical top navigation bar Cancel / Confirm (`ToolbarItem(placement: .cancellationAction)` / `.confirmationAction`) — never pinned bottom save bars or colliding keyboard toolbars.
- **Semantic Surfaces:** System background elevation hierarchy (`systemBackground`, `secondarySystemBackground`, `tertiarySystemBackground`, `systemGroupedBackground`, `secondarySystemGroupedBackground`) and semantic foregrounds (`.primary`, `.secondary`, `.tertiary`, `.tint`). These adapt automatically across Light, Dark, Elevated Dark (sheets/popovers), and Increased Contrast.

### Layer B — Authored Identity (Where Brand Lives)
Native does **not** mean generic. Apple's own flagship apps (Books, Music, Journal, Fitness, Freeform, Weather) each feel unmistakable while sharing the exact same native floor. Express identity here:
1. **Accent & Semantic Tints:** One cohesive brand accent (`AccentColor` in Asset Catalog, tuned for Light, Dark, and High Contrast) plus disciplined semantic status colors.
2. **Typography Voice:** System Dynamic Type hierarchy paired deliberately with `.fontDesign(.serif | .rounded | .default)` or a single curated editorial display face (always scaled via `@ScaledMetric` or `Font.custom(_:size:relativeTo:)`).
3. **Iconography & App Icon Craft:** Consistent SF Symbol weight/rendering mode (`.hierarchical`, `.palette`, `.monochrome`), custom domain symbols that match SF optical weight, and a tactile app icon.
4. **Tactile Motion & Haptics:** Purposeful `.sensoryFeedback(...)`, continuous interactive gestures, fluid spring curves, and `.contentTransition(.numericText())`.
5. **Empty States & Copy Voice:** Warm, concise, domain-authentic `ContentUnavailableView` states and microcopy that speaks like a thoughtful human, never a corporate SaaS tooltip.
6. **1–2 Signature Moments:** Every memorable app has at most one or two bespoke hero moments (e.g., an atmospheric Now Playing canvas, a tactile book-reading surface, an editorial hero card, or a live waveform). Document them explicitly in `BRAND.md` so audits protect them while keeping surrounding chrome canonical.

---

## 2. The Canonical Gate

Before writing or approving *any* custom UI component, surface override, or piece of chrome, pass it through three gates:

1. **System Equivalent Gate:** *Does SwiftUI on the target OS already provide a native control, container, or modifier for this?*
   - If yes, use the native component unless there is a concrete, user-visible capability gap.
2. **Cupertino Neighbor Gate:** *Open Apple Books, Notes, Mail, Reminders, and Music on iOS 27. Would Apple put this indicator, banner, tip, border, or custom background here?*
   - If none of Apple's flagship apps need this chrome, your app almost certainly doesn't either.
3. **Signature Budget Gate:** *If this intentionally bends a canonical surface rule (e.g., custom canvas ground or bespoke control), is it one of the 1–2 documented Signature Moments in `BRAND.md`?*
   - If no, revert to the canonical floor. If yes, verify it still passes Dynamic Type AX, Dark/Elevated Dark, Reduced Motion, and VoiceOver.

---

## 3. The Restraint Rule (Anti-Chrome Discipline)

Web design critiques often push scores up by *adding* affordances (onboarding banners, inline tips, persistent status indicators, extra confirmation chrome, helper footers). On Apple platforms, **adding unrequested chrome lowers craft quality**.

Examples of **Restraint Violations** that Lickable actively penalizes:
- **Nagging Inline Tips:** Custom `"Tip: Swipe left to … [Got it]"` cards or dismissible list footers. Teach through standard Apple gestures and clean affordances instead.
- **Redundant Status Chrome:** Persistent `Offline` badges or banners in the navigation bar of an offline-first app where local operation is the default expectation. Surface connectivity only at the moment a user-initiated network action actually requires it.
- **Colliding Keyboard Toolbars:** Floating `ToolbarItemGroup(placement: .keyboard)` `"Done"` pills on iOS 26/27 sheets where native `.scrollDismissesKeyboard(.interactively)`, Return-key submission (`.submitLabel`), or top-bar confirmation already handles dismissal cleanly.
- **Pinned Bottom Sheet Action Bars:** Full-width custom `"Save"` buttons pinned via `.safeAreaInset(edge: .bottom)` inside forms/sheets instead of canonical `.confirmationAction` / `.cancellationAction` toolbar items.
- **Decorative Clutter:** Hairline dividers added manually inside `List` (which already draws inset separators), triple-nested card borders, or tiny `.caption2` metadata pills jammed beside every row title.

> **Litmus test:** Ask *"What can I delete from this screen so the user's content breathes?"* Removing a superfluous badge or footer is almost always a bigger craft win than adding a decorative gradient.

---

## 4. Phased, Screen-Scoped Craft

Large cross-repo "fix everything" batches consistently introduce subtle visual regressions (curtain collapse jumps, label width shifts between states, broken sheet dismiss chains, VoiceOver focus traps).

Always work in **small, verifiable phases**:
1. Pick **one screen or one flow** (e.g., Library List, Add Item Sheet, Detail Reader).
2. Capture a **Before** screenshot (compact iPhone + unfolded iPhone Duo if applicable).
3. Apply focused, minimal SwiftUI changes.
4. Build, run, and capture **After** screenshots across Light, Dark, and AX Dynamic Type.
5. Inspect the live accessibility tree and verify zero visual jumps on state transitions.
6. Only then move to the next screen.

---

## 5. Cross-Platform Extension Architecture (v1 → v2)

Lickable separates **Universal Apple Craft** from **Platform Overlays** so it stays cross-cutting as an app grows across Apple's ecosystem:

- **Universal Core (always applies):** Semantic surfaces, Dynamic Type / text legibility, WCAG AA contrast, zero-jump transitions, Restraint Rule, Undo & dismiss integrity, VoiceOver semantics, `Reduce Motion` / `Reduce Transparency` parity.
- **v1 Overlay — iOS / iPadOS / iPhone Duo:** Touch-first ≥44×44pt targets, Liquid Glass floating tab/toolbars, sheet detents & top-bar confirmation, continuous width/height resizability (`AnyLayout`, `ViewThatFits`, `GridItem(.adaptive)`), iPhone Duo posture continuity (`ArrangementView`, `reservedRegions`, vertical bars).
- **v2 Overlays (planned):**
  - **macOS:** Pointer hover/focus rings, keyboard shortcuts & menu bar commands (`Commands`), `Settings` scenes, toolbar item customization, multi-window restoration, compact pointer density.
  - **watchOS:** Glanceable radial/Digital Crown ergonomics, OLED black-ground discipline, Smart Stack widgets, crisp wrist-raise scannability.
  - **visionOS:** Glassmorphic window depth, eye-tracking hover effects (`.hoverEffect`), ornaments, comfort viewing angles, spatial audio feedback.
