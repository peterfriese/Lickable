# Lickable Showcase — Without vs. With the Skill

What actually changes when an AI coding agent builds native iOS SwiftUI apps **without** Lickable vs. **with** Lickable?

To answer that honestly — without cherry-picked snippets or synthetic strawman prompts — we gave the **exact same model** (**Gemini Neon (High)** via Antigravity CLI `agy 1.6.4`) **3 realistic, full-featured iOS 26+ SwiftUI app briefs**, starting from identical XcodeGen scaffolds:

- **Arm A (`without-lickable/`):** Run in an isolated `/tmp/` directory outside this repository with `agy plugin disable lickable`, `--no-server`, and `--disable-slash-commands`. Zero Lickable rules, zero Lickable skill context.
- **Arm B (`with-lickable/`):** Run with `agy plugin enable lickable` using the exact same base product prompt plus the standard Lickable skill workflow (`init` / `shape` → build → `lickable detect` + `lickable contrast` → `flowdeck build`).

All **6 complete Xcode projects** compiled on the first pass, launched live on an **iPhone 18 Pro (iOS 27.2)** Simulator, and were audited deterministically across 65 SwiftSyntax AST rules, Asset Catalog WCAG 2.1 contrast, and live VoiceOver accessibility trees.

> **Zero Skill Pollution:** Everything in `showcase/` lives strictly at the repository level for GitHub visitors. `skills/lickable/` (installed via `npx skills add peterfriese/Lickable`, Claude Code, Cursor, Codex, and OpenCode), `HarnessInstaller` `--mode copy` for Antigravity, and `.github/workflows/release.yml` remain completely clean and unaffected.

---

## Executive Scorecard (Same Model · Same Prompts · 6 Compilable Apps)

| App | Arm | Build | Swift LOC | AST + Contrast Findings | WCAG Contrast Fails | Craft Score | Live AX Undersized (`<44pt`) | Live AX Score | Case Study |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **RoastLog** *(Coffee Journal & Timer)* | Without Lickable | PASS | 2,593 | **23** *(3E · 14W · 6I)* | 1 *(4.03:1)* | 81.34 / 100 | 5 controls *(31–32pt)* | 44.44 | [roastlog/README.md](./roastlog/README.md) |
| **RoastLog** *(Coffee Journal & Timer)* | **With Lickable** | **PASS** | **2,224** *(−14%)* | **0** | **0** *(≥5.52:1)* | **100 / 100** | **1** *(system 36pt toolbar)* | **80.00** | [roastlog/README.md](./roastlog/README.md) |
| **Spindle** *(Vinyl Library & Queue)* | Without Lickable | PASS | 2,977 | **66** *(11E · 37W · 18I)* | 2 *(3.79:1)* | 49.00 / 100 | 7 *(34–38pt Play/Next/chips)* | 56.25 | [spindle/README.md](./spindle/README.md) |
| **Spindle** *(Vinyl Library & Queue)* | **With Lickable** | **PASS** | **2,227** *(−25%)* | **0** | **0** *(≥5.91:1)* | **100 / 100** | **5** *(52pt Play/Next fixed)* | **68.75** | [spindle/README.md](./spindle/README.md) |
| **TripLedger** *(Group Expense Splitter)* | Without Lickable | PASS | 2,714 | **27** *(6E · 13W · 8I)* | 1 *(3.98:1)* | 74.66 / 100 | 12 *(14pt Settle Up + chips)* | 25.00 | [tripledger/README.md](./tripledger/README.md) |
| **TripLedger** *(Group Expense Splitter)* | **With Lickable** | **PASS** | **2,269** *(−16%)* | **0** | **0** *(≥5.52:1)* | **100 / 100** | **0** | **100.00** | [tripledger/README.md](./tripledger/README.md) |

**Three headline patterns emerged across every single app:**
1. **14–25% Less Code, More Native Craft:** Replacing hand-rolled chip rows, custom KPI tile grids, inline tips, and `GeometryReader` hacks with canonical `List(.insetGrouped)`, `Picker(.segmented)`, `ViewThatFits`, `AnyLayout`, `GlassEffectContainer`, and `LabeledContent` simultaneously cut code size and eliminated **all 116 static craft/contrast findings (116 → 0)** with **zero `.lickable/ignores.json` suppressions**.
2. **Dynamic Type AX3 Survival:** Without Lickable, fixed font sizes and rigid `HStack`s collapsed at Accessibility Extra Large (`V / 6 / 0` letter-stacking in RoastLog; `+ / €13 / 6.00` mid-number wrapping in TripLedger; completely unscaled text in Spindle). With Lickable, `AnyLayout` and `ViewThatFits` gracefully reflowed metrics, pickers, and balance bars.
3. **Real Restraint & Layer Discipline:** Without Lickable, the model added redundant full-width `+ Add Expense` buttons below a `+` toolbar button, inline help footers, overlapping `"LOADED"` badges on album typography, and sub-44pt touch targets (`14pt` Settle Up link, `36pt` transport buttons). With Lickable, every app authored a concise `PRODUCT.md` + `BRAND.md`, reserved iOS 26 Liquid Glass for floating chrome, and shipped quiet Apple-flagship clarity.

---

## Visual Highlights

### 1. [RoastLog](./roastlog/README.md) — Specialty Coffee Brew Journal & Pour-Over Timer
*Utility / Offline-First Tracker · Signature Moment: Multi-Stage Pour-Over Bloom Ring*

![RoastLog interactive walkthrough — Without Lickable vs With Lickable](./roastlog/media/side-by-side.gif)

- **Watch full-resolution MP4:** [`roastlog/media/side-by-side.mp4`](./roastlog/media/side-by-side.mp4)
- **Interactive HTML Wipe/Flip Gallery:** [`roastlog/media/compare/review-gallery.html`](./roastlog/media/compare/review-gallery.html)
- **Biggest visual difference:** At AX3 Dynamic Type, the baseline's `V60` badge collapses vertically into `V / 6 / 0` and clips `Chemex`, while the Lickable version reflows summary metrics vertically via `ViewThatFits` and switches the segmented method filter into a native menu picker.

---

### 2. [Spindle](./spindle/README.md) — Vinyl Record Library & Listening Queue
*Editorial Media / Collection · Signature Moments: Procedural Modernist Sleeves + iOS 26 Liquid Glass Now Spinning Bar*

![Spindle interactive walkthrough — Without Lickable vs With Lickable](./spindle/media/side-by-side.gif)

- **Watch full-resolution MP4:** [`spindle/media/side-by-side.mp4`](./spindle/media/side-by-side.mp4)
- **Interactive HTML Wipe/Flip Gallery:** [`spindle/media/compare/review-gallery.html`](./spindle/media/compare/review-gallery.html)
- **Biggest visual difference:** Clean museum-grade album sleeves (zero `"LOADED"` badge covering `"MILES DAVIS"`), an authentic iOS 26 `GlassEffectContainer` floating Now Spinning bar with `52×52pt` circular glass Play/Next controls (vs. `38pt`/`36pt` in baseline), and a calm Apple Music queue sheet with zero inline tip footers.

---

### 3. [TripLedger](./tripledger/README.md) — Group Trip Expense Splitter
*Data / Finance Utility · Signature Moment: Proportional Diverging Balance Bar (Custom SwiftUI `Layout`)*

![TripLedger interactive walkthrough — Without Lickable vs With Lickable](./tripledger/media/side-by-side.gif)

- **Watch full-resolution MP4:** [`tripledger/media/side-by-side.mp4`](./tripledger/media/side-by-side.mp4)
- **Interactive HTML Wipe/Flip Gallery:** [`tripledger/media/compare/review-gallery.html`](./tripledger/media/compare/review-gallery.html)
- **Biggest visual difference:** Eliminates the duplicate full-width `+ Add Expense` button, collapses two scrolling 28pt chip bars into a clean native segmented payer picker + toolbar category menu, lifts VoiceOver AX score from **25.0 → 100.0** (12 undersized controls → 0), and transforms AX3 Dynamic Type from broken mid-number wrapping (`€463.2 / 5`) into a clean stacked layout.

---

## 4. Brownfield Sloppy-to-Marvel Makeover: [TapeNote](./tapenote/README.md)

*Field Recorder & Acoustic Journal · Locked 11-Test Suite · 3-Way Comparison + 4-Stage Studio Filmstrip + Cross-Model Blind Visual Panel*

Greenfield scaffolds are only half the test. In [tapenote/README.md](./tapenote/README.md), we started from an authentically vibe-coded sloppy app (`00-sloppy/`, **70 findings, 49/100 craft, 4.35 live AX**) with a locked Swift Testing suite (`Tests/TapeNoteTests.swift`, SHA-256 verified untouched) and ran a head-to-head brownfield rescue on the same model: **Unassisted *"Make it Jony Ive"*** vs. **Lickable 3-Phase Studio Makeover with live visual inspection**.

| Stage / Arm | Locked Tests | AST Findings | Asset WCAG | Craft Score | Live AX Score | Blind Visual Panel *(Claude Opus 5.5 + Gemini Neon)* |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`00-sloppy`** *(Vibe-Coded Baseline)* | 11/11 PASS | 70 | 0 tokens | 49 / 100 | 4.35 *(22/23 `<44pt`)* | *(baseline)* |
| **`01-unassisted-redesign`** *(No Lickable)* | 11/11 PASS | 73 | 0 tokens | 49 / 100 | 0.00 *(14/14 `<44pt`)* | **0 / 14** *(0–7 · 0–7)* |
| **`02-lickable-makeover`** *(With Lickable)* | **11/11 PASS** | **0** | **28/28 PASS** | **100 / 100** | **100.00** *(0 `<44pt`)* | **14 / 14** *(7–0 · 7–0)* |

![TapeNote 4-Stage Studio Filmstrip — Sloppy Baseline to Lickable Makeover](./tapenote/media/tapenote-filmstrip-framed.png)

- **Take the Blind Pepsi Challenge yourself:** [`tapenote/media/blind-pepsi-challenge/review-gallery.html`](./tapenote/media/blind-pepsi-challenge/review-gallery.html) *(generated via `lickable compare --blind`)*
- **Read the full TapeNote Makeover Case Study:** [`tapenote/README.md`](./tapenote/README.md)

---

## Try Any of the Apps Yourself

Every app directory is a complete, standalone Xcode project with zero third-party dependencies. Open any `.xcodeproj` directly in Xcode 26+ (or build with FlowDeck):

```bash
# Example: launch both RoastLog arms side-by-side on your iOS Simulator
open showcase/roastlog/without-lickable/RoastLog.xcodeproj
open showcase/roastlog/with-lickable/RoastLog.xcodeproj

# Or reproduce the deterministic Lickable audit on any arm:
./skills/lickable/scripts/lickable detect showcase/spindle/without-lickable
./skills/lickable/scripts/lickable detect showcase/spindle/with-lickable
./skills/lickable/scripts/lickable contrast showcase/tripledger/with-lickable
```

Read [METHODOLOGY.md](./METHODOLOGY.md) for the exact prompts, model configuration, isolation steps, and capture scripts.
