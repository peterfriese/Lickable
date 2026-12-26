# `lickable init` — App Identity & Native Contracts

Use `lickable init` once when onboarding Lickable to a SwiftUI app (or whenever an outdated web-style `DESIGN.md` needs to be replaced with a clean native Apple foundation).

**Goal:** Produce two lean, durable, version-controlled documents at the project root (or `docs/`):
1. **`PRODUCT.md`** — who the app is for, core jobs-to-be-done, offline/data posture, and primary user flows.
2. **`BRAND.md`** — authored visual & tactile identity *within* the Cupertino Craft Floor, including the **1–2 Signature Moments** and **Explicit Native Contracts**.

---

## Step 1: Inspect Existing Project Context

Before asking the user questions, inspect the repository silently:
- Check deployment targets (iOS 26/27, iPadOS, iPhone Duo, macOS/watchOS/visionOS roadmap).
- Check `Assets.xcassets` (`AccentColor`, app icon, named semantic colors), custom fonts in `Info.plist`, and existing `PRODUCT.md`, `BRAND.md`, or legacy `DESIGN.md`.
- Identify the app's primary navigation shell (`TabView`, `NavigationSplitView`, `NavigationStack`) and persistence model (offline-first SwiftData/SQLite/CoreData vs. live-cloud).
- If a legacy `DESIGN.md` exists and contains web-first prescriptions (hardcoded hex page backgrounds, `.scrollContentBackground(.hidden)`, custom segmented pills, inline tips, floating keyboard bars), flag those conflicts explicitly and propose replacing `DESIGN.md` with `BRAND.md`.

---

## Step 2: Interactive Alignment (Ask Only What Isn't Obvious)

Keep the interview crisp (3–5 focused questions max, pre-filling what you inferred from code):
1. **Apple Neighbor Reference:** Which 1–2 Apple flagship apps feel closest in tone and density? (e.g., *Books*, *Notes*, *Reminders*, *Mail*, *Music*, *Journal*, *Fitness*, *Freeform*).
2. **Target Form Factors (v1):** Compact iPhone, unfolded iPhone Duo, iPad (Split View / Stage Manager)? Any planned v2 macOS/watchOS/visionOS targets?
3. **Brand Voice & Accent:** What single accent color + typography design (`.default`, `.serif`, `.rounded`, or 1 editorial display font) defines the app?
4. **Signature Moments (Max 2):** Which 1–2 moments deserve bespoke visual or tactile craft (while all surrounding navigation, lists, forms, and sheets stay strictly canonical)?
5. **Restraint Contracts:** Confirm non-negotiable quietness rules (e.g., *"Offline-first: zero global Offline toolbar chrome"*, *"No onboarding tip footers"*, *"Canonical top-bar sheet Commit/Cancel"*).

---

## Step 3: Write `PRODUCT.md` and `BRAND.md`

### `PRODUCT.md` Template (keep under ~80 lines)
```markdown
# <App Name> — Product Charter

## Purpose & Audience
<2–3 sentences: what problem this solves and for whom.>

## Target Platforms & Form Factors
- **Primary (v1):** iOS 26/27 (compact iPhone, unfolded iPhone Duo), iPadOS
- **Future (v2):** <e.g. macOS, watchOS, or None>

## Data & Connectivity Posture
- **Offline posture:** <Offline-first local store / Hybrid sync / Online-required>
- **Sync visibility rule:** <e.g., Quiet by default; surface network state only when an explicit online action fails.>

## Core User Flows
1. **<Flow 1>:** <1-line description>
2. **<Flow 2>:** <1-line description>
3. **<Flow 3>:** <1-line description>
```

### `BRAND.md` Template (keep under ~100 lines — timeless, never pixel-brittle)
```markdown
# <App Name> — Brand & Native Craft Contract

## Cupertino Neighbor Bar
<e.g., "Apple Books meets Apple Notes: warm editorial focus for reading, dead-quiet canonical chrome everywhere else.">

## Authored Identity (Layers Apple Leaves Open)
- **Accent Color:** `<ColorName>` (Light: `#...`, Dark: `#...`, High Contrast verified ≥4.5:1)
- **Typography Voice:** `<e.g., System SF Pro for UI chrome; .serif Dynamic Type for titles & reading surfaces>`
- **Iconography:** `<e.g., SF Symbols default weight, .hierarchical rendering, bare glyphs inside glass controls>`
- **Motion & Haptics:** `<e.g., Crisp .snappy springs for toggles; subtle .sensoryFeedback on completion; full Reduce Motion parity>`
- **Copy Voice:** `<e.g., Calm, direct, no exclamation marks, no nagging tooltips>`

## Signature Moments (Budget: Max 2)
1. **<Moment 1 — e.g., Book Hero / Reading Session Canvas>:** <What makes it special and which exact screen/component owns it.>
2. **<Moment 2 — optional>:** <What makes it special and which exact screen/component owns it.>

## Explicit Native Contracts (Do Not Violate)
- Standard lists and settings use `List(.insetGrouped)` / `Form` with untouched semantic surfaces.
- Sheets use canonical top-bar `.cancellationAction` / `.confirmationAction` (no pinned bottom save bars, no floating keyboard `"Done"` pills).
- Dirty forms enforce `.interactiveDismissDisabled` + discard confirmation.
- Zero invented chrome (no inline `"Tip: … Got it"` footers, no global `Offline` toolbar badges).
- Continuous layout adaptivity across compact iPhone, unfolded iPhone Duo, and iPad (no `UIScreen.main` or `UIDevice` idiom branching).
```

---

## Step 4: Verify Alignment

- Confirm both files are concise, free of hardcoded pixel offsets, and free of contradictions with iOS 26/27 HIG.
- Recommend running `lickable audit` next to establish a clean baseline across static rules and live Simulators.
