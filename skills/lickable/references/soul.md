# `lickable soul` — Design Souls (Standards, Blends & Custom Originals)

> *"Licks are the chops (native Apple rules). **Soul** is the feeling."*

Use `lickable soul` to give a SwiftUI project an intentional, unmistakable aesthetic point of view — by adopting one of Lickable's **12 built-in designer Standards**, **blending** two influences, or authoring your own reusable **Original** studio style.

---

## The Iron Rule: Native Floor Holds, Soul Shapes the Open Layers

A Soul operates strictly inside **Layer B (Authored Identity)** of the Cupertino Craft Floor (`references/craft-principles.md`). It **never** overrides **Layer A (the Native Floor)**:
- Canonical SwiftUI structure (`NavigationStack`, `NavigationSplitView`, `TabView`, `List(.insetGrouped)`, `Form`, `.sheet` top-bar actions), semantic surfaces, Dynamic Type AX2/AX3, WCAG AA/AAA contrast, VoiceOver clarity, and the Restraint Rule always hold.
- Every Soul translates a designer's underlying philosophy into native SwiftUI levers: **spatial rhythm & density**, **chromatic signal discipline**, **typography & symbol voice**, **spring physics & haptics**, **microcopy**, **Signature Moment archetypes**, and a **3-question Critique Lens**.
- Every Soul includes explicit **Anti-Caricature Guardrails** so adopting a master never produces visual cosplay (e.g., no skeuomorphic Braun grilles for Rams, no Android FABs for Duarte, no sub-AA grey text for Mies).

---

## 1. The 12 Built-In Standards (`skills/lickable/souls/*.md`)

Run `"<skill_dir>/scripts/lickable" soul list` to inspect all built-in Standards and any custom Originals, or `lickable soul show <id>` to read a full profile:

| ID | Designer | Companies & Lineage | Known For | SwiftUI Essence |
| :--- | :--- | :--- | :--- | :--- |
| `jony-ive` | **Jony Ive** | Apple, LoveFrom | iMac, iPod, iPhone, MacBook, iOS 7 | Optical precision, concentric geometry, luminous Liquid Glass depth, deference |
| `dieter-rams` | **Dieter Rams** | Braun, Vitsœ | SK 4, T3 Radio, ET 66, 606 Shelving, *10 Principles* | Functional honesty ("Less, but better"), calm neutrals + one signal accent |
| `mies-van-der-rohe` | **Ludwig Mies van der Rohe** | Bauhaus, IIT | Barcelona Pavilion, Farnsworth House, Seagram Building | Architectural proportion, generous negative space, structural grid poise |
| `matias-duarte` | **Matias Duarte** | Danger, Palm, Google | Hiptop, webOS cards, Material Design | Tactile humanity, expressive tonal palettes, meaningful spatial motion |
| `susan-kare` | **Susan Kare** | Apple, NeXT, Pinterest | Original Mac icons, Happy Mac, Command ⌘, Chicago/Geneva | Warm human charm, unmistakable silhouette iconography, approachable voice |
| `massimo-vignelli` | **Massimo Vignelli** | Unimark, Vignelli Assoc. | NYC Subway signage & map, American Airlines, Knoll | Modernist editorial wayfinding, tight 2–3 tier type scale, bold contrast |
| `kenya-hara` | **Kenya Hara** | MUJI, Nippon Design Center | MUJI identity & packaging, *Designing Design*, *White* | Emptiness (*ku*) as a calm vessel, serene organic restraint, zero urgency |
| `jesper-kouthoofd` | **Jesper Kouthoofd** | Teenage Engineering, Acne | OP-1, OP-XY, Pocket Operators, Playdate | Playful precision instrument, tabular/monospaced telemetry, mechanical haptics |
| `edward-tufte` | **Edward Tufte** | Yale, Graphics Press | *Visual Display of Quantitative Information*, Sparklines | High data-ink ratio, zero chartjunk, crisp small multiples & inline labels |
| `bill-atkinson` | **Bill Atkinson** | Apple, General Magic | Lisa, QuickDraw, MacPaint, HyperCard | Direct manipulation, zero-modal fluidity, fearless Undo, joyful tools |
| `charles-and-ray-eames` | **Charles & Ray Eames** | Eames Office, Herman Miller, Vitra | Eames Lounge Chair, Molded Plywood, *Powers of Ten* | Warm mid-century humanism, hospitable flows, honest everyday joy |
| `don-norman` | **Don Norman** | Apple Fellow, Nielsen Norman Group | *The Design of Everyday Things*, coined "UX", Signifiers | Unmistakable affordances, natural mapping, zero "Norman Doors", error recovery |

*(Use `soul: "pure"` or omit `soul` in `BRAND.md` for pure, uncolored Cupertino Craft Floor.)*

---

## 2. Applying or Blending Souls in a Project

### Apply a Standard (or Original)
```bash
"<skill_dir>/scripts/lickable" soul use dieter-rams "<project_root>"
```
This writes `soul: "dieter-rams"` into `BRAND.md` YAML frontmatter (creating a clean `BRAND.md` stub if needed).

### Blend Two Souls (With Clear Layer Ownership)
Blending works best when each soul owns distinct craft dimensions instead of averaging everything into mush:
```bash
"<skill_dir>/scripts/lickable" soul blend dieter-rams:75 susan-kare:25 "<project_root>"
```
This writes `soul` and `soul_blend` to `BRAND.md`:
```yaml
soul: "dieter-rams"
soul_blend:
  - id: "susan-kare"
    weight: 0.25
    role: "iconography & empty-state warmth"
```
When blending, state explicitly in `BRAND.md` which soul governs **structure/density/palette** (primary) and which governs **warmth/iconography/motion/copy** (secondary).

---

## 3. Authoring Your Own Original Style (3 Paths)

Custom **Originals** are standard Markdown + YAML frontmatter files stored in:
- **Project-local (team-shared, committed):** `<project_root>/.lickable/souls/<id>.md`
- **Global personal house style (reused across all your apps):** `~/.config/lickable/souls/<id>.md`

*(Resolution order: Project Original → Global Original → Built-in Standard.)*

### Path A — Interactive Composition (`compose`)
Ask the user **5 crisp taste questions** (skip any already answered):
1. **Name & Inspiration:** What should we call this Original (e.g., `nordic-workshop`, `paper-ink`, `studio-house`), and what 2–3 physical objects, buildings, publications, or apps embody its feeling?
2. **Density & Spatial Rhythm:** Airy editorial calm (`density: 2–4`), balanced utility (`5–6`), or crisp instrument telemetry (`7–8`)?
3. **Chromatic & Surface Posture:** Monochrome + single functional signal, warm organic neutrals, or expressive tonal palette?
4. **Typography, Motion & Tactility:** Preferred `.fontDesign` (`default`, `serif`, `rounded`, `monospaced`), motion feel (`crisp`, `fluid`, `weighted`, `lively`), and haptic posture (`minimal`, `subtle`, `mechanical`, `expressive`)?
5. **Non-Negotiable Anti-Patterns:** What 1–2 visual clichés should this style strictly refuse?

Scaffold the file with the CLI, then fill in its ethos, pass-specific guidance, Signature Moment archetypes, anti-caricature guardrails, and 3 critique questions:
```bash
"<skill_dir>/scripts/lickable" soul compose "<id>" --name "<Display Name>" "<project_root>"
# Or save globally as your reusable personal house style:
"<skill_dir>/scripts/lickable" soul compose "<id>" --name "<Display Name>" --global
```

### Path B — Save a Blend as a Named Original
```bash
"<skill_dir>/scripts/lickable" soul blend dieter-rams:70 susan-kare:30 --save-as warm-braun "<project_root>"
```
Creates `.lickable/souls/warm-braun.md` with weighted axes and merged guidance that you can refine by hand.

### Path C — Extract a Soul from an Existing App or Moodboard
Combine with `references/document.md`:
1. Inspect an existing SwiftUI codebase (`Assets.xcassets`, `.fontDesign`, spring curves, `.sensoryFeedback`, empty states) and/or user-supplied reference screenshots.
2. Distill the observed aesthetic into the 5 axes (`restraint`, `density`, `warmth`, `playfulness`, `motion_expressiveness`), `swiftui_defaults`, pass guidance, and anti-caricature guardrails.
3. Write the resulting Original to `.lickable/souls/<id>.md` (or `--global`) and verify it with:
   ```bash
   "<skill_dir>/scripts/lickable" soul validate "<project_root>"
   ```

---

## 4. Auditioning Souls Visually (`compare` & `live`)

When choosing between two candidate souls (e.g., `dieter-rams` vs. `matias-duarte` on a flagship screen):
1. Keep Layer A identical and implement the Layer B differences (accent strategy, type voice, symbol weight/rendering, density, spring feel) for each candidate.
2. Use `references/compare.md` (`lickable compare --label-a "Dieter Rams" --label-b "Matias Duarte"`) for high-DPI side-by-side contact sheets + interactive HTML review gallery, or `references/live.md` for an in-Simulator `#if DEBUG` Soul switcher.
3. Once the user picks a winner, run `lickable soul use <winner>` and tear down temporary comparison scaffolding cleanly.
