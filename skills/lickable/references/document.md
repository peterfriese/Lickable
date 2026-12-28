# `lickable document` — Reverse-Engineer & Sync `BRAND.md` From Existing Code

Use `lickable document` on **brownfield SwiftUI apps** (or after major polish/extraction passes) to inspect the actual codebase and generate or sync an accurate, concise `BRAND.md` + `PRODUCT.md` without guesswork.

> **Authoritative Apple Resource Routing:**
> Run `scripts/lickable doctor --json` and `scripts/lickable contrast --json` first to collect objective ground truth from the project's build files and Asset Catalogs.

---

## Step 1: Inventory Actual App Identity Signals

Inspect the repository automatically before writing prose:
1. **Build & Target Metadata (`scripts/lickable context --format json`):**
   - `IPHONEOS_DEPLOYMENT_TARGET` / `Package.swift` platforms
   - `TARGETED_DEVICE_FAMILY` (iPhone, iPad, opt-in iPhone Duo)
   - App name and existing `PRODUCT.md` / `BRAND.md` / legacy `DESIGN.md`
2. **Asset Catalog (`Assets.xcassets` + `scripts/lickable contrast`):**
   - `AccentColor.colorset` and all named `.colorset` entries (Light, Dark, High Contrast values + WCAG AA status)
   - `AppIcon.appiconset` (or `.icon` layered glass icon on iOS 26+)
3. **Typography (`Info.plist` + Swift source scan):**
   - Bundled custom fonts (`UIAppFonts`)
   - `.fontDesign(...)` usage (`.serif`, `.rounded`, `.monospaced`, `.default`)
   - Any `Font` extensions or `@ScaledMetric` definitions
4. **Navigation Shell & Component Styles:**
   - Top-level shell (`TabView`, `NavigationSplitView`, `NavigationStack`)
   - Custom `ButtonStyle`, `LabelStyle`, `GroupBoxStyle`, and `ViewModifier` declarations
   - SF Symbol rendering modes (`.hierarchical`, `.palette`, `.monochrome`) and `.sensoryFeedback` usage
5. **Candidate Signature Moments:**
   - Identify any custom visual/interactive hero views (e.g., custom Canvas/Metal/MeshGradient views, audio/media canvases, bespoke onboarding/summary heroes) and confirm with the user which **1–2** are intentional Signature Moments vs. accidental non-canonical drift.

---

## Step 2: Reconcile Drift vs. Intention

Present a crisp 10-line summary of what exists in code today, highlighting:
- **Intentional Brand Decisions** to codify in `BRAND.md` YAML frontmatter
- **Accidental Drift** (e.g., 6 scattered hex colors, missing Dark variants in `Assets.xcassets`, stray `.scrollContentBackground(.hidden)`) that should be queued for `lickable palette` / `lickable audit` rather than blessed in `BRAND.md`

---

## Step 3: Write or Update `BRAND.md` (and `PRODUCT.md` if Missing)

- Use the structured YAML frontmatter templates defined in `references/init.md` (`schema_version: 1`, `cupertino_neighbors`, optional `soul`, `accent_color`, `typography_design`, `signature_moments`).
- Optionally extract the app's observed design philosophy into a reusable Original Soul (`.lickable/souls/<id>.md` or `--global`) via `references/soul.md`.
- Keep `BRAND.md` **under ~100 lines**, timeless, and free of brittle pixel measurements or screen checklists.
- Run `scripts/lickable context` afterward to confirm the CLI parses every frontmatter field cleanly.
