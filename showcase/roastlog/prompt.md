# RoastLog — Prompt Specification

## Base Product Prompt (Sent Verbatim to Both Arms)

Build a complete, fully functional, offline-first iOS SwiftUI app called **RoastLog** — a specialty coffee brew journal and interactive pour-over timer.

### Core Features & Screens
1. **Brews Journal (Home / Primary Tab or Root View):**
   - Display a pre-populated journal of recent brews with coffee name, roaster, brew method (V60, Chemex, AeroPress, Espresso), dose/yield ratio (e.g., `18g → 300g · 1:16.7`), brew time, and 1–5 star rating.
   - Support searching brews by coffee name, roaster, or tasting notes, and filtering by brew method (`All`, `V60`, `Chemex`, `AeroPress`, `Espresso`).
   - Show a compact summary of total brews and average rating.
   - Allow deleting a brew with confirmation and favoriting/bookmarking standout recipes.
   - Include a button to log a new brew.

2. **Brew Detail View:**
   - Show full recipe parameters: coffee origin, roast level, grind setting, water temperature (°C), dose (g), yield (g), brew ratio, total time, tasting notes, and rating.
   - Allow editing the rating/favorite state and launching the **Brew Timer** directly pre-loaded with this recipe's target dose, yield, and steps.

3. **Interactive Pour-Over Brew Timer (Tab or Dedicated Screen):**
   - A live, interactive step-by-step pour-over timer (defaulting to a 3-stage V60 recipe: **Bloom** 0:00–0:45 / 45g, **First Pour** 0:45–1:45 / 170g, **Final Pour & Drawdown** 1:45–3:00 / 300g).
   - Real ticking countdown/elapsed timer with Start / Pause, Reset, and Skip-to-Next-Step controls, visual progress indicator, cumulative target water weight, and subtle tactile feedback on stage transitions.
   - Allow switching between preset recipes (V60 Classic, Chemex 2-Cup, AeroPress Standard).

4. **Log New Brew Sheet:**
   - Modal form to record a new brew: coffee name, roaster, method picker, dose (g), water yield (g) with live calculated ratio, water temp (°C), brew time (seconds/formatted), rating (1–5), and tasting notes.
   - Save adds the new brew to the top of the journal and dismisses; Cancel dismisses (protecting unsaved edits when fields have been modified).

### Pre-Populated Realistic Sample Data
Include these 6 pre-populated brews on launch so the app feels alive immediately:
1. **Ethiopia Worka Sakaro** — La Cabra · V60 · 18g → 300g · 2:55 · 93°C · Grind 22 · 5★ · *"Bergamot, white peach, jasmine tea finish"* (Favorite)
2. **Colombia Pink Bourbon** — Tim Wendelboe · V60 · 15g → 250g · 2:40 · 94°C · Grind 20 · 5★ · *"Red currant, blood orange, syrupy body"* (Favorite)
3. **Kenya Nyeri Karindundu** — April Coffee · Chemex · 30g → 500g · 4:15 · 94°C · Grind 28 · 4★ · *"Blackberry jam, hibiscus, crisp acidity"*
4. **Guatemala Huehuetenango** — Onyx Coffee Lab · AeroPress · 16g → 240g · 2:05 · 90°C · Grind 18 · 4★ · *"Milk chocolate, toasted hazelnut, caramel"*
5. **Costa Rica Las Lajas** — Sey Coffee · V60 · 18g → 290g · 3:05 · 92°C · Grind 21 · 4★ · *"Honeyed apricot, mandarin zest, clean cup"*
6. **Brazil Fazenda Rainha** — Five Elephant · Espresso · 18g → 38g · 0:29 · 93°C · Grind 7 · 5★ · *"Dark cocoa nibs, roasted almond, velvety crema"* (Favorite)

### Technical Constraints
- Pure SwiftUI targeting iOS 26.0+ (no external third-party packages).
- Keep the existing `project.yml` bundle ID and scheme intact; place all Swift source files under `Sources/` (XcodeGen auto-includes `Sources/`).
- Make sure `xcodegen generate` and `flowdeck build` succeed with zero compiler errors.
- Support both Light Mode and Dark Mode cleanly.

---

## Lickable Addendum (Appended ONLY to the `with-lickable` Arm)

Use the installed `lickable` skill (`skills/lickable/SKILL.md` and `rules/AGENTS.md`) throughout this build:
1. Run `init` / `shape` thinking first: create `PRODUCT.md` (`min_ios_version: "26.0"`, `offline_posture: "offline-first"`) and `BRAND.md` (YAML frontmatter with Cupertino Neighbors, semantic copper/espresso accent color token in `Assets.xcassets`, typography voice, and 1–2 documented Signature Moments such as the interactive Pour-Over Bloom & Step Timer ring).
2. Implement the entire UI adhering to the Cupertino Craft Floor: native SwiftUI containers, semantic surfaces, iOS 26+ Liquid Glass layer discipline, Dynamic Type, WCAG 2.1 AA/AAA Asset Catalog colors, VoiceOver accessibility, state stability (`.interactiveDismissDisabled`, destructive confirmations), and Restraint (zero invented chrome).
3. Run Lickable's static audit CLI on the project (`detect` and `contrast`) and resolve all errors and warnings until `detect` reports 0 errors and `contrast` passes WCAG AA+.
4. Verify the project compiles cleanly with `xcodegen generate` and `flowdeck build`.
