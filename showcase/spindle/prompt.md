# Spindle — Prompt Specification

## Base Product Prompt (Sent Verbatim to Both Arms)

Build a complete, fully functional, offline-first iOS SwiftUI app called **Spindle** — a personal vinyl record library, crate organizer, and listening queue companion.

### Core Features & Screens
1. **Collection Library (Primary Screen):**
   - Showcase the user's vinyl collection in an artwork-forward grid (with a toggle to switch between Grid and List view).
   - Generate crisp, distinctive geometric/typographic procedural album cover art in SwiftUI (unique palette, sleeve typography, and minimal graphic motif per record — no missing image placeholders!).
   - Support searching by album title, artist, label, or genre, plus filtering by crate/collection (`All`, `Late Night Jazz`, `Ambient & Electronic`, `Indie Classics`, `Favorites`).
   - Include a button to add a new vinyl record to the collection.

2. **Album Detail View:**
   - Prominent vinyl sleeve artwork, album title, artist, release year, record label, pressing info (e.g., `180g Gatefold · Japan Press`), spin count, and personal listening notes.
   - Complete side-by-side tracklist organized by **Side A** and **Side B** with track durations.
   - Actions to **"Play Now"** (loads the record into the Now Spinning bar and increments spin count), **"Add to Queue"**, toggle **Favorite**, and delete record (with confirmation).

3. **Persistent "Now Spinning" Floating Bar & Queue Sheet:**
   - When a record is spinning (pre-loaded with *Kind of Blue* paused or ready on launch), show a compact, non-obtrusive floating "Now Spinning" bar above the bottom edge with mini sleeve art, album/track title, Play/Pause toggle, and Next Track button.
   - Tapping the Now Spinning bar opens a **Now Spinning & Listening Queue** sheet displaying the currently spinning record, side/track progress, transport controls, and the upcoming queue (with ability to reorder or clear queued records).

4. **Add Record Sheet:**
   - Modal form to catalog a new LP: album title, artist, year, label, genre, crate, pressing format (`12" LP`, `2xLP`, `7" Single`), and listening notes.
   - Save adds the record to the library and dismisses; Cancel dismisses safely (guarding unsaved changes).

### Pre-Populated Realistic Sample Data
Include these 8 pre-populated vinyl records on launch (with realistic Side A / Side B tracklists):
1. **Kind of Blue** — Miles Davis · 1959 · Columbia · Late Night Jazz · `180g Mono Reissue` · 14 spins (Favorite)
2. **Music for Airports** — Brian Eno · 1978 · Polydor · Ambient & Electronic · `UK Original Press` · 11 spins (Favorite)
3. **In Rainbows** — Radiohead · 2007 · XL Recordings · Indie Classics · `180g Gatefold` · 19 spins (Favorite)
4. **A Love Supreme** — John Coltrane · 1965 · Impulse! · Late Night Jazz · `Acoustic Sounds 180g` · 9 spins
5. **Selected Ambient Works 85–92** — Aphex Twin · 1992 · Apollo · Ambient & Electronic · `2xLP Reissue` · 12 spins
6. **Rumours** — Fleetwood Mac · 1977 · Warner Bros. · Indie Classics · `45 RPM 2xLP` · 16 spins (Favorite)
7. **Chet Baker Sings** — Chet Baker · 1954 · Pacific Jazz · Late Night Jazz · `Tone Poet 180g` · 8 spins
8. **Untrue** — Burial · 2007 · Hyperdub · Ambient & Electronic · `2xLP Gatefold` · 7 spins

### Technical Constraints
- Pure SwiftUI targeting iOS 26.0+ (no external third-party packages).
- Keep the existing `project.yml` bundle ID and scheme intact; place all Swift source files under `Sources/` (XcodeGen auto-includes `Sources/`).
- Make sure `xcodegen generate` and `flowdeck build` succeed with zero compiler errors.
- Support both Light Mode and Dark Mode cleanly.

---

## Lickable Addendum (Appended ONLY to the `with-lickable` Arm)

Use the installed `lickable` skill (`skills/lickable/SKILL.md` and `rules/AGENTS.md`) throughout this build:
1. Run `init` / `shape` thinking first: create `PRODUCT.md` (`min_ios_version: "26.0"`, `offline_posture: "offline-first"`) and `BRAND.md` (YAML frontmatter with Cupertino Neighbors like Apple Music & Apple Books, semantic vinyl-amber/warm-crimson accent token in `Assets.xcassets`, editorial serif + SF Pro typography voice, and 1–2 documented Signature Moments such as the procedural vinyl sleeve artwork and the iOS 26 Liquid Glass floating "Now Spinning" accessory).
2. Implement the entire UI adhering to the Cupertino Craft Floor: proper iOS 26+ Liquid Glass layer separation (`GlassEffectContainer`, floating chrome over scrolling content, bare SF Symbols), adaptive `GridItem(.adaptive)` layout, Dynamic Type, WCAG 2.1 AA/AAA Asset Catalog colors, VoiceOver accessibility, state stability, and Restraint (zero invented chrome).
3. Run Lickable's static audit CLI on the project (`detect` and `contrast`) and resolve all errors and warnings until `detect` reports 0 errors and `contrast` passes WCAG AA+.
4. Verify the project compiles cleanly with `xcodegen generate` and `flowdeck build`.
