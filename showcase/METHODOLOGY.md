# Showcase Methodology & Reproducibility

This document records the exact experimental setup used to generate, build, audit, and capture all 6 apps in `showcase/`.

## Environment & Model Metadata

| Property | Value |
| :--- | :--- |
| **Agent Harness** | Antigravity CLI (`agy 1.6.4`) |
| **Pinned Model (All 6 Runs)** | **Gemini Neon (High)** (`--model gemini-4-neon-high`) |
| **Xcode / SDK** | Xcode `27.2` (Build `27B52`), Swift `6.0`, Deployment Target `iOS 26.0` |
| **Simulator** | `iPhone 18 Pro` (`iOS 27.2`), status bar normalized to `9:41`, full signal, 100% battery |
| **Lickable Version** | `v1.0.0` (65 SwiftSyntax AST rules across 9 composable Licks + WCAG 2.1 Asset Catalog contrast engine) |
| **Build & Simulator Automation** | FlowDeck CLI `1.37.1` + XcodeGen + `ffmpeg` |
| **Run Date** | December 27–28, 2026 |

---

## Strict Fairness & Uncontamination Controls

A common flaw in skill demos is generating the "before" app inside a session that already has the skill's rules injected, or prompting the model to "write a naive/bad UI". We avoided both:

1. **Identical Starting Scaffolds:** Both arms start from the exact same minimal XcodeGen template (`project.yml`, minimal `@main` App entry point, placeholder `ContentView`, empty `AccentColor.colorset` and `AppIcon.appiconset`). Only the bundle identifier (`*.without` vs. `*.with`) and display name differ so both apps install side-by-side on the same Simulator.
2. **Identical Base Product Prompts:** Every app has a single realistic product specification (`prompt.md`) describing features, interactive flows, and exact pre-populated sample data — with **zero** hints about Lickable rules, Apple HIG anti-patterns, or Liquid Glass pitfalls.
3. **True Baseline Isolation (`without-lickable`):**
   - Staged in `/tmp/lickable-showcase-workspaces/<app>/without-lickable/` (completely outside the `Lickable` repository so `skills/lickable/SKILL.md` and `rules/AGENTS.md` cannot be discovered).
   - Executed while `agy plugin disable lickable` is active, with `--no-server` (fresh embedded language server reading the disabled plugin state directly from disk), `--new-project`, and `--disable-slash-commands`.
   - `agy plugin enable lickable` is always restored via an `EXIT` trap immediately after the baseline runs complete.
4. **Authentic Skill Usage (`with-lickable`):**
   - Executed in `/tmp/lickable-showcase-workspaces/<app>/with-lickable/` with `agy plugin enable lickable` active and the same `--no-server --new-project --model gemini-4-neon-high` flags.
   - Receives the exact same base product prompt plus the standardized 4-step Lickable addendum recorded verbatim in each app's `prompt.md`.
5. **Zero-Suppression Verification:** All 3 `with-lickable` apps achieved **0 findings** in `lickable detect` and **0 failures** in `lickable contrast` without creating a single `.lickable/ignores.json` suppression entry.
6. **Honest Reporting (Including Imperfections):** Every run was kept as-generated without hand-editing SwiftUI views afterward. Where live Simulator inspection revealed subtle polish opportunities even in a 100/100 static-score `with-lickable` app (for example, Spindle's 2-column artwork grid tightness at AX3 Dynamic Type or 32pt horizontal crate pills), we call those out openly in the case study.

---

## Exact CLI Commands

### Generation (`showcase/scripts/run_showcase_arm.py`)

```bash
# Baseline arm (inside isolated /tmp workspace, Lickable plugin disabled)
agy plugin disable lickable
agy --no-server --new-project --disable-slash-commands \
  --model gemini-4-neon-high --dangerously-skip-permissions \
  --output-format json -p "<base prompt>"

# Lickable arm (inside isolated /tmp workspace, Lickable plugin enabled)
agy plugin enable lickable
agy --no-server --new-project \
  --model gemini-4-neon-high --dangerously-skip-permissions \
  --output-format json -p "<base prompt + Lickable addendum>"
```

### Verification & Media Capture (`showcase/scripts/capture_showcase_media.py`)

For each app, both arms are launched live on `iPhone 18 Pro` via FlowDeck (pressing Home between launches to prevent top-left back-to-app status bar breadcrumbs):

1. **Static Matrix:** Light (`large`), Dark (`large`), and Accessibility Extra Large (`accessibility-extra-large`) screenshots captured via `flowdeck ui simulator screen --screenshot`.
2. **VoiceOver AX Tree Audit:** Parsed from the Light-mode accessibility tree JSON, checking every interactive control (`button`, `link`, `switch`, `toggle`, `tab`, `slider`) for missing/symbol-raw labels and sub-44pt touch targets (excluding system container roles such as `TabGroup`).
3. **Interactive Secondary Screens & Screencasts:** Driven via `flowdeck ui simulator` taps/scrolls while recording H.264 video via `flowdeck simulator record --stop-file`, capturing paired Detail, Timer/Balances/Queue, and Creation Sheet screens.
4. **Visual Comparisons:**
   - Native CoreGraphics side-by-side contact sheets + interactive wipe/flip HTML gallery via `./skills/lickable/scripts/lickable compare`.
   - Labeled side-by-side MP4 (`libx264`, CRF 25) and compact inline GitHub GIF (`8 fps`, 560px wide, 96-color palette) via CoreGraphics/CoreText header banner + `ffmpeg`.

---

## Zero-Pollution Packaging Guarantee

- **`skills/lickable/`** contains zero references to or files from `showcase/`. Users installing via `npx skills add peterfriese/Lickable`, Claude Code, Cursor, Codex, or OpenCode receive only the lightweight skill + CLI shim.
- **`HarnessInstaller.swift`** (`.antigravity` in `--mode copy`) copies only the shipped plugin payload (`plugin.json`, `skills/`, `rules/`, `assets/`, `LICENSE`), verified by `LickableCoreTests.multiHarnessInstaller()`.
- **`.github/workflows/release.yml`** packages only the universal macOS `lickable` binary.
