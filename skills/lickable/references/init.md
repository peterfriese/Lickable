# `lickable init` — App Identity, Hybrid Discovery & Native Contracts

Use `lickable init` once when onboarding Lickable to a SwiftUI app (or whenever an outdated web-style `DESIGN.md` needs to be replaced with a clean native Apple foundation).

**Goal:** Produce:
1. **`PRODUCT.md`** *(committed)* — structured YAML frontmatter (deployment target, form factors, connectivity posture) + purpose and core flows.
2. **`BRAND.md`** *(committed)* — structured YAML frontmatter (accent, typography, 1–2 Signature Moments) + Cupertino Neighbor bar and Explicit Native Contracts.
3. **`.lickable/env.json`** *(gitignored)* — machine-local tool inventory and capability-ordered adapters discovered via hybrid CLI + runtime MCP probing.

---

## Step 1: Run Hybrid Tool & Project Discovery

1. Run the Swift CLI environment probe from the project root:
   ```bash
   "<skill_dir>/scripts/lickable" doctor --json "<project_root>"
   ```
   This discovers:
   - Active Xcode version, developer dir, and local `AdditionalDocumentation/*.md` path
   - Installed Simulators (compact iPhone, iPad, and iPhone Duo if present)
   - Project deployment target (`IPHONEOS_DEPLOYMENT_TARGET` / `Package.swift`) and targeted device families
   - Local CLIs (`flowdeck`, `rocketsim`, `sosumi`, `xcodebuild`, `xcrun simctl`, `swiftlint`, `swiftformat`, `periphery`)
   - Cooperating Apple skills (`swiftui-specialist`, `swiftui-whats-new-27`, `swiftui-liquid-glass`, `swiftui-iphone-duo`, `app-resizability`, etc.)
   - Static MCP config entries (`phonerig`, `sosumi`, `flowdeck`, Xcode MCP)
2. **Merge Live Runtime MCPs:** Check your active agent session's runtime-visible MCP tools (for example `phonerig_phonerig`, `sosumi`, or Xcode MCP servers provided by installed plugins that may not appear in static JSON configs). Merge any live-detected MCP tools into the `tools` and `adapters` sections, then write `.lickable/env.json` (or run `lickable doctor --write-env` first and augment it).
3. **Ensure Gitignore Hygiene:** Confirm `.lickable/env.json` is listed in `.gitignore` while allowing team-shared `.lickable/config.json` and `.lickable/ignores.json` to be committed.

---

## Step 2: Inspect Existing Project Context & Legacy `DESIGN.md`

Before asking questions, inspect the repository silently:
- Review `Assets.xcassets` (`AccentColor`, app icon, named semantic colors), custom fonts in `Info.plist`, and existing `PRODUCT.md`, `BRAND.md`, or legacy `DESIGN.md`.
- Identify the app's primary navigation shell (`TabView`, `NavigationSplitView`, `NavigationStack`) and persistence model (offline-first SwiftData/SQLite/CoreData vs. hybrid sync vs. online-required).
- **Legacy Web `DESIGN.md` Migration:** If an existing `DESIGN.md` contradicts canonical iOS controls (e.g., prescribes hardcoded hex page grounds, `.scrollContentBackground(.hidden)`, custom segmented pills, inline tip footers, or floating keyboard bars), flag those conflicts explicitly to the user and propose superseding `DESIGN.md` with `BRAND.md`.

---

## Step 3: Interactive Alignment (Ask Only What Isn't Obvious)

Keep the interview crisp (3–5 focused questions max, pre-filling what `lickable doctor` and repo inspection already inferred):
1. **Apple Neighbor Reference:** Which 1–2 Apple flagship apps feel closest in tone and density? (e.g., *Books*, *Notes*, *Reminders*, *Mail*, *Music*, *Journal*, *Fitness*, *Freeform*, *Stocks*, *Health*).
2. **Target Platforms & Form Factors:** Confirm minimum iOS version (e.g., iOS 18.0 vs. iOS 26.0+), whether iPad Split View / Stage Manager is targeted, and whether **iPhone Duo** is explicitly in scope.
3. **Connectivity Posture:** Is the app `offline-first` (works locally by default; no persistent global `Offline` toolbar badges), `hybrid`, or `online-required` (honest connectivity status is user-critical)?
4. **Design Soul (Optional):** Ask if they want to anchor the app's aesthetic in one of Lickable's **12 built-in Standards** (`jony-ive`, `dieter-rams`, `mies-van-der-rohe`, `matias-duarte`, `susan-kare`, `massimo-vignelli`, `kenya-hara`, `jesper-kouthoofd`, `edward-tufte`, `bill-atkinson`, `charles-and-ray-eames`, `don-norman`), blend two (e.g., `dieter-rams:75 susan-kare:25`), author a custom **Original** (`references/soul.md`), or keep `"pure"` Cupertino Craft Floor.
5. **Brand Voice & Signature Moments (Max 2):** Confirm the single brand accent color, typography voice (`.default`, `.serif`, `.rounded`, `.monospaced`, or 1 editorial font), and at most **1–2 Signature Moments** that earn bespoke visual/tactile craft.

---

## Step 4: Write `PRODUCT.md` and `BRAND.md` (With YAML Frontmatter)

Both files start with clean YAML frontmatter parsed automatically by `lickable detect`, `lickable licks`, and `lickable context`.

### `PRODUCT.md` Template (keep under ~80 lines)
```markdown
---
schema_version: 1
app_name: "<App Name>"
min_ios_version: "26.0"        # e.g. "17.0", "18.0", "26.0"
platforms: ["ios"]             # e.g. ["ios", "ipados"]
targets_ipad: true
targets_iphone_duo: false      # set true only when explicitly targeting iPhone Duo
offline_posture: "offline-first" # "offline-first" | "hybrid" | "online-required"
---

# <App Name> — Product Charter

## Purpose & Audience
<2–3 sentences: what problem this solves and for whom.>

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
---
schema_version: 1
cupertino_neighbors: ["Notes", "Reminders"]
soul: "pure"                   # "pure" | Standard ID (e.g. "dieter-rams") | custom Original ID
# soul_blend:                  # optional secondary influence with explicit layer ownership
#   - id: "susan-kare"
#     weight: 0.25
#     role: "iconography & empty-state warmth"
accent_color: "AccentColor"
typography_design: "default"   # "default" | "serif" | "rounded" | "monospaced"
signature_moments:
  - id: "hero-canvas"
    name: "<Moment 1 Name>"
    owner: "<ScreenOrViewName.swift>"
    rationale: "<Why this moment earns bespoke craft>"
---

# <App Name> — Brand & Native Craft Contract

## Cupertino Neighbor Bar
<e.g., "Apple Notes meets Apple Reminders: crisp editorial clarity with dead-quiet canonical chrome everywhere else.">

## Authored Identity (Layers Apple Leaves Open)
- **Accent Color:** `<ColorName>` (Light, Dark, and High Contrast verified ≥4.5:1)
- **Typography Voice:** `<e.g., System SF Pro for UI chrome; .rounded Dynamic Type for metric callouts>`
- **Iconography:** `<e.g., SF Symbols default weight, .hierarchical rendering, bare glyphs inside toolbar/glass controls>`
- **Motion & Haptics:** `<e.g., Crisp .snappy springs for toggles; subtle .sensoryFeedback on completion; full Reduce Motion parity>`
- **Copy Voice:** `<e.g., Calm, direct, verb-specific button labels, no nagging tooltips>`

## Signature Moments (Budget: Max 2)
1. **<Moment 1> (`hero-canvas`):** <What makes it special and which exact screen/component owns it.>
2. **<Moment 2 — optional>:** <What makes it special and which exact screen/component owns it.>

## Explicit Native Contracts (Do Not Violate)
- Standard lists and settings use `List(.insetGrouped)` / `Form` with untouched semantic surfaces.
- Sheets use canonical top-bar `.cancellationAction` / `.confirmationAction` (no pinned bottom save bars, no colliding keyboard `"Done"` pills).
- Dirty forms enforce `.interactiveDismissDisabled` + discard confirmation.
- Zero invented chrome (no inline `"Tip: … Got it"` footers; respect `offline_posture` in `PRODUCT.md`).
- Continuous layout adaptivity across targeted window sizes (no `UIScreen.main` or `UIDevice` idiom branching).
```

---

## Step 5: Verify Alignment

- Run `"<skill_dir>/scripts/lickable" context "<project_root>"` to verify the YAML frontmatter, detected targets, and active Licks parse cleanly.
- Recommend running `lickable audit` next to establish a deterministic AST + live Simulator baseline.
