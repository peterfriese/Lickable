# `lickable polish` — Surgical Visual & Tactile Finish Pass

Use `lickable polish` on **one screen or flow at a time** when the architecture is already canonical and you want to elevate optical alignment, state transitions, tactile feedback, and loading/media craft to flagship Apple quality.

Never turn `polish` into a multi-screen redesign or add unrequested chrome.

> **Apple Resource Routing:** Consult local Xcode `AdditionalDocumentation` (`SwiftUI-New-Toolbar-Features.md`) and `developer.apple.com/tutorials/data/design/human-interface-guidelines/layout.md` when resolving spacing or visual hierarchy tradeoffs.

---

## Pre-Flight

1. Confirm target scope (one screen or user flow — e.g., *Activity Feed*, *Item Detail*, *Compose Sheet*).
2. Check `BRAND.md` so you preserve documented Signature Moments and brand accent/typography voice.
3. Check `PRODUCT.md` / `lickable context` for deployment target (`min_ios_version`).
4. Capture a **Before** Simulator screenshot (Light + Dark + AX2 if list-heavy).

---

## The 6 Surgical Polish Checks

### 1. Optical Alignment & Row Geometry
- **Top-aligned multi-line rows:** Align thumbnails, artwork, and leading icons to `.top` (or `.firstTextBaseline` for single-line label pairs) rather than `.center`, so rows remain anchored as titles wrap to 2–3 lines or scale up at AX Dynamic Type.
- **Bottom metadata & status pills:** Place status chips/pills on a dedicated bottom row under the subtitle — never squeezed beside the title on the trailing edge where they crush titles.
- **Consistent corner concentricity:** Nested rounded elements must share concentric radii (use `ConcentricRectangle` / `.containerShape` when targeting iOS 26+, or exact `innerRadius = outerRadius - padding` on iOS 17–18).
- **Optical icon margins:** Pair SF Symbols inside buttons/labels using `Label("...", systemImage: "...")` so baseline alignment and spacing track Dynamic Type automatically.

### 2. Zero-Jump State Transitions
Test every interactive toggle, filter switch, counter increment, and expandable section in the screen:
- **No horizontal label shift:** Dynamic labels that alternate widths (e.g., `"Paused"` ↔ `"04:12"`, currency deltas, badge counts, timer ticks) must use `.monospacedDigit()`, `.contentTransition(.numericText())`, or stable width anchoring so neighbors never jitter.
- **No curtain collapse jumps:** Conditional sections (`if isExpanded { ... }`) must animate height/opacity cleanly with a deterministic spring and clipped container — never snapping sibling rows upward or flashing half-drawn dividers.
- **Stable list identity:** Verify `ForEach` uses stable `Identifiable` IDs (never `enumerated()` offsets or mutable `\.self`) so insertions, completions, and reorders animate smoothly instead of cross-fading the whole list.

### 3. Tactile Micro-Feedback & Press States
- **Declarative haptics:** Attach `.sensoryFeedback(...)` on meaningful state commits (completion toggle, favorite, filter change, swipe-action commit, destructive confirmation) — never spam haptics on scroll ticks or passive renders.
- **Clear press feedback:** Standard `List` rows and native `Button` styles provide tactile highlight feedback automatically. If any custom interactive card exists inside a Signature Moment, ensure it has a responsive, subtle `ButtonStyle` press state (gentle opacity/scale feedback that respects `accessibilityReduceMotion`).
- **Full hit areas:** Verify every interactive row, icon button, and disclosure control has a ≥44×44pt hit target with `.contentShape(Rectangle())` (or `.contentShape(.rect(cornerRadius: ...))`).

### 4. Loading, Empty & Image States
- **Images (`AsyncImage` / cached artwork):** Always render a calm placeholder of the **exact final aspect ratio/frame** (never jumping from 0×0 when loaded), smooth fade-in transition, and crisp fallback placeholder (e.g., tinted SF Symbol on `.secondarySystemFill`) on failure.
- **Empty states:** Use native `ContentUnavailableView` (and `ContentUnavailableView.search(text:)` for filtered search results) with concise, warm, domain-authentic copy — never raw blank screens or nagging onboarding cards.
- **Skeleton / progress discipline:** Prefer subtle inline `ProgressView()` or `.redacted(reason: .placeholder)` only when latency exceeds ~300ms; never flash spinners on instant local loads.

### 5. Contrast & Color Hygiene
- Verify status pills and solid badges hit **WCAG AA ≥4.5:1** text contrast in both Light and Dark modes (avoid low-contrast pastel text on pastel background).
- Check dark media backdrops (album artwork, photos, video frames): controls floating over imagery must be flat ≥44×44pt with crisp contrast (subtle gradient scrim where needed), never unreadable hairline ghosts.
- Confirm `.tint(.accentColor)` reads cleanly in Dark Mode and Increased Contrast.

### 6. Restraint Sweep (Delete Before You Add)
Before wrapping up, scan the screen for anything that can be **removed**:
- Duplicate section headers or redundant manual dividers inside `List`
- Superfluous secondary labels repeating what's already clear from context
- Any leftover debug badges, helper tips, or unused toolbar buttons

---

## Verification & Handoff

1. Build & run on Simulator; capture **After** screenshots (Light, Dark, AX2).
2. Toggle interactive states live (filter change, expand/collapse, sheet open/dismiss) to verify zero layout jumps.
3. Summarize the exact micro-improvements made (before → after) and note any aesthetic choice worth a `lickable compare` A/B check.
