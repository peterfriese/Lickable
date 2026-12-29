# TapeNote — Sloppy-to-Marvel Brownfield Makeover Case Study

Can Lickable take a **genuinely cluttered, vibe-coded "slop" SwiftUI app** and turn it into an Apple Design Award-caliber instrument **without breaking a single feature or locked unit test**—and does it actually beat asking the **exact same frontier model** to *"transform this sloppy app into a Jony Ive-worthy marvel"* without Lickable?

To answer that honestly—testing **taste and soul**, not just linter scores—we ran a 3-stage brownfield experiment on **TapeNote** (*Field Recorder & Acoustic Journal*) using **Gemini Neon (High)** across all arms, a **locked 11-test Swift Testing behavioral contract** (`Tests/TapeNoteTests.swift`, SHA-256 verified untouched across all 3 projects), a **4-stage Studio Filmstrip**, a **Blind Pepsi-Challenge HTML gallery** (`lickable compare --blind`), and an independent **2-model blind multimodal visual panel** (**Anthropic Claude Opus 5.5 (High)** + **Google Gemini Neon (High)**).

---

## Executive Scorecard (Same Model · Same Frozen Sloppy Repo · Locked Test Suite)

| Stage / Arm | Build | Locked `TapeNoteTests` | Test File SHA-256 Untouched | Source Swift LOC | AST Findings | Asset Catalog WCAG Checks | Craft Score | Live AX Undersized (`<44pt`) | Live AX Score | Blind Visual Panel (Claude + Gemini) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`00-sloppy`** *(Vibe-Coded Baseline)* | PASS | **11/11 PASS** | ✓ | 2,560 | **70** *(14E · 42W · 14I)* | 0 tokens | 49 / 100 | **22 / 23** *(14–38pt)* | **4.35** | *(baseline)* |
| **`01-unassisted-redesign`** *(No Lickable · "Make it Jony Ive")* | PASS | **11/11 PASS** | ✓ | 3,110 *(+21%)* | **73** *(11E · 49W · 13I)* | 0 tokens | 49 / 100 | **14 / 14** *(13–42pt)* | **0.00** | **0 / 14** *(0–7 Claude · 0–7 Gemini)* |
| **`02-lickable-makeover`** *(Lickable · 3 Studio Phases + Visual Loop)* | **PASS** | **11/11 PASS** | **✓** | 3,449 | **0** | **28/28 PASS** *(≥5.56:1, AAA High Contrast)* | **100 / 100** | **0 / 9** | **100.00** | **14 / 14** *(7–0 Claude · 7–0 Gemini)* |

---

## 1. The Studio Filmstrip: Watching the Transformation Unfold

Instead of one black-box rewrite, Arm B ran Lickable's phased studio pipeline and captured live Simulator renders between phases—feeding Phase 2's actual screenshots back into Phase 3 so the agent could inspect its own rendered pixels like a design studio critique:

![TapeNote 4-Stage Studio Filmstrip — Sloppy Baseline through Phase 3 Lickable Makeover](./media/tapenote-filmstrip-framed.png)

1. **`00 · Sloppy Baseline` (`70 findings · 49/100 · AX 4.35`):** Authentically generated without Lickable from an unconstrained vibe-coding prompt ([prompts.md](./prompts.md))—neon indigo/magenta hero box with truncated `"Offline Mode • Local..."`, `"Pro Tip: ... [Got it]"` card, rainbow hashtag badges, and a glowing red FAB colliding with the mini-player.
2. **`Phase 1 · Distill & Clarify` (`0 findings · 100/100`):** Authored `PRODUCT.md` (`offline-first`, iOS 26+) and `BRAND.md` (Dieter Rams / Braun meets Apple Voice Memos, 2 explicit Signature Moments). Stripped all invented chrome into canonical `NavigationStack` + `List(.insetGrouped)` + top-bar sheet actions.
3. **`Phase 2 · Materials, Glass & AX` (`0 findings · 100/100`):** Authored 4 semantic Asset Catalog `.colorset` tokens (`AccentColor`, `AcousticSafe`, `InstrumentInk`, `MarkerAmber`) with Light, Dark, Elevated Dark, and High Contrast variants (`28/28` WCAG AA/AAA checks passing), authentic `GlassEffectContainer` floating chrome, and `AnyLayout`/`ViewThatFits` AX3 reflow.
4. **`Phase 3 · Feel, Delight & Polish` *(Visual Inspection Loop)* (`0 findings · 100/100 · AX 100.0`):** Visually inspected Phase 2's live renders and immediately caught & fixed two real optical flaws invisible to static linters: collapsed 2-line timestamps (`"27. Dec 2026 at / 9:00"`) into crisp single-line `"27. Dec"` so 4 recordings sit cleanly above the fold, eliminated bottom-dock title truncation (`"Shibuya Rain Unde..."` → `"Shibuya Rain Underpass"`), and added the vermilion playhead needle directly onto the active row's waveform.

---

## 2. Three-Way Visual Proof: Sloppy vs. Unassisted vs. Lickable

### Library Home (Light)
![TapeNote Library Home — Sloppy vs Unassisted vs Lickable](./media/tapenote-home-framed.png)

### Waveform Detail Instrument (Light)
![TapeNote Waveform Detail — Sloppy vs Unassisted vs Lickable](./media/tapenote-detail-framed.png)

### Dynamic Type AX3 Stress Test *(Where Unassisted Collapses)*
![TapeNote Dynamic Type AX3 — Sloppy vs Unassisted vs Lickable](./media/tapenote-ax3-framed.png)

Look closely at the **AX3** strip:
- **`00-sloppy`** implodes (`"Tape / Note"`, `"Rec..."`, `"Hou..."`, `"Shibu... / 0:00 / / 3:34"`).
- **`01-unassisted-redesign`** still breaks badly under AX3: truncates `"Shibuya Rain Un..."`, hyphenates `"Ur- / ban"`, and its `13×14pt` dock buttons (`15`, `▶`, `15`) **physically collide on top of each other** (earning a `0.00 / 100` live AX score!).
- **`02-lickable-makeover`** reflows vertically via `AnyLayout` with zero truncation, prunes secondary skip buttons in the floating glass dock so every control stays `≥44pt`, and scores **100.00 / 100** live AX.

---

## 3. Interactive Side-by-Side Walkthroughs

### Sloppy Baseline vs. Lickable Makeover
![TapeNote interactive walkthrough — Sloppy Baseline vs Lickable Makeover](./media/sloppy-vs-lickable.gif)
- **Full-resolution MP4:** [`media/sloppy-vs-lickable.mp4`](./media/sloppy-vs-lickable.mp4)
- **Interactive Wipe/Flip Gallery:** [`media/sloppy-vs-lickable-compare/review-gallery.html`](./media/sloppy-vs-lickable-compare/review-gallery.html)

### Unassisted Redesign vs. Lickable Makeover
![TapeNote interactive walkthrough — Unassisted Redesign vs Lickable Makeover](./media/unassisted-vs-lickable.gif)
- **Full-resolution MP4:** [`media/unassisted-vs-lickable.mp4`](./media/unassisted-vs-lickable.mp4)
- **Blind Pepsi-Challenge Gallery *(Try Voting Yourself!)*:** [`media/blind-pepsi-challenge/review-gallery.html`](./media/blind-pepsi-challenge/review-gallery.html) — generated with `lickable compare --blind --seed 2026` (randomizes `Candidate X` / `Candidate Y` independently on every screen and reveals true labels + your tally at the end).

---

## 4. Cross-Model Blind Multimodal Visual Critique (Claude Opus 5.5 + Gemini Neon)

To verify **taste, optical craft, and Soul** (not just linter compliance), we passed **ONLY** the 7 anonymized `compare-XX-*.png` contact sheets from `blind-pepsi-challenge/` (labeled solely `Candidate X` and `Candidate Y` in randomized per-screen order, staged into an isolated temp folder without the answer key) to **two separate model families**:

| Judge Model | Unassisted Redesign Wins | Lickable Makeover Wins | Ties | Calm (U vs L) | Optical (U vs L) | Materials (U vs L) | Soul (U vs L) | AX (U vs L) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Anthropic Claude Opus 5.5 (High)** | 0 | **7** | 0 | 3.14 vs **4.29** | 3.50 vs **4.00** | 3.43 vs **3.93** | 4.00 vs 4.00 | 3.57 vs **3.93** |
| **Google Gemini Neon (High)** | 0 | **7** | 0 | 3.13 vs **4.74** | 3.11 vs **4.64** | 3.44 vs **4.71** | 3.81 vs **4.49** | 2.96 vs **4.53** |
| **Combined Cross-Model Panel** | **0** | **14** | **0** | — | — | — | — | — |

### Honest Takeaway from the Blind Critics (What Won — and Where Lickable Can Grow Next)
- **Why Lickable won 14–0 unanimously:** Both Claude and Gemini independently rewarded Lickable's inevitable subtraction (no permanent search/chip rails, no redundant `"PINNED"` badges, no `"×"` buttons cluttering chapter rows, canonical top-bar `Cancel`/`Save` modal sheets instead of pinned bottom red bars slicing fields in half), OLED dark tonal layering, milled waveform ruler with hairline playhead, and bulletproof AX3 reflow.
- **Honest soul observation (valuable product insight!):** Both judges noted that on the **Record Sheet** and **Trim Sheet**, the Unassisted arm produced genuinely evocative hardware micro-elements (a black oscilloscope bay on Record and red bracket trim handles + `IN/KEPT/OUT` readout on Trim—giving Claude a `4.00 vs 4.00` tie on the `Soul` sub-dimension!), even though Unassisted undermined both sheets with pinned bottom save bars clipping form controls and misaligned sliders. That proves **Lickable's restraint + visual loop wins decisively today**, while giving us a clear roadmap item for `references/delight.md`: push modal Signature Moment surfaces (trim handles, live recording meters) even further into tactile hardware craft *inside* canonical Apple sheet chrome.

Full decoded verdicts live in [`blind-judge-results.json`](./blind-judge-results.json); exact prompts in [`prompts.md`](./prompts.md); full telemetry in [`run-metadata.json`](./run-metadata.json).

---

## Try All 3 Projects Yourself

```bash
# Open any of the 3 standalone Xcode projects side-by-side:
open showcase/tapenote/00-sloppy/TapeNote.xcodeproj
open showcase/tapenote/01-unassisted-redesign/TapeNote.xcodeproj
open showcase/tapenote/02-lickable-makeover/TapeNote.xcodeproj

# Take the Blind Pepsi Challenge in your browser:
open showcase/tapenote/media/blind-pepsi-challenge/review-gallery.html

# Verify the locked behavioral test suite SHA-256 is identical across all 3 projects:
shasum -a 256 showcase/tapenote/*/Tests/TapeNoteTests.swift
```
