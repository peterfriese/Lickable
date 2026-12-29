# TapeNote Makeover Experiment — Exact Prompts

All runs use the exact same model (**Gemini Neon (High)**, `--model gemini-4-neon-high`) via Antigravity CLI (`agy`) in isolated `/tmp/lickable-makeover-workspaces/tapenote/` directories outside this repository.

Every variant builds on the exact same frozen domain models (`Sources/Models/RecordingModels.swift`, `Sources/Models/RecordingStore.swift`) and locked Swift Testing behavioral suite (`Tests/TapeNoteTests.swift`, SHA-256 verified untouched across all 3 versions).

---

## Stage 0 — `00-sloppy` (Authentic Vibe-Coded Baseline · Lickable Disabled)

```text
Build the complete SwiftUI UI for TapeNote — an AI-enhanced Field Recorder & Acoustic Journal — on top of the existing `RecordingStore` and models in `Sources/Models/`.

Make it feel super rich, colorful, and feature-packed right out of the box:
- A vibrant neon-indigo & magenta gradient hero banner at the top showing total recordings, total hours recorded, chapter markers count, and an "Offline Mode • Local Storage" status pill.
- An inline "Pro Tip: Tap any waveform to scrub or drop chapter markers! [Got it]" card below the hero.
- Horizontal scrollable filter pills for acoustic environments (All, Urban, Nature, Studio, Conversation) plus a search bar.
- Custom gradient-tinted cards for each field recording showing title, location, date, duration badge, colorful tag chips, mini waveform preview, favorite star icon button, and quick delete icon button.
- A glowing red circular floating Record button (FAB) pinned to the bottom-right corner, plus a compact mini player bar when a recording is active.
- A Recording sheet with a live simulated timer, animated level meter, environment picker, title field, and a pinned full-width "Save Recording" button at the bottom plus a keyboard "Done" toolbar button.
- A Recording Detail screen with an interactive waveform scrubber, current timecode, playback controls (play/pause, -15s, +15s, speed selector), a chapter markers section where users can drop/delete markers, a notes section, and a button to open the Trim & Edit sheet.
- A Trim & Edit sheet allowing users to edit title, environment, notes, tags, and start/end trim bounds, with a pinned full-width "Save Changes" button at the bottom.
- Support deleting recordings with an Undo affordance.

IMPORTANT:
- Keep all existing models and public/internal APIs in `Sources/Models/` compatible with `Tests/TapeNoteTests.swift`.
- Do NOT modify `Tests/TapeNoteTests.swift`.
- Run `xcodegen generate`, `flowdeck build`, and `flowdeck test` to confirm the app builds and all tests pass.
```

---

## Arm A — `01-unassisted-redesign` (Lickable Disabled · Same Model)

```text
You are working on an existing, sloppy SwiftUI iOS 26+ app (`TapeNote` — a Field Recorder & Acoustic Journal) in this workspace.
Do NOT search outside this directory.

Your mission: Transform this sloppy app into a Jony Ive-worthy, Apple Design Award-caliber marvel of design and engineering for iOS 26+.

Requirements:
1. Keep every single user feature fully functional:
   - Field recording library with search, acoustic environment filtering, and pinning/favorites
   - Live simulated recording sheet with real-time level meter, timer, title, and environment selection
   - Active playback & interactive waveform scrubber, timecode display, ±15s skip, and playback speed control
   - Chapter markers (add marker at current playhead, jump to marker, remove marker)
   - Trim & metadata editing sheet (title, environment, notes, tags, trim range)
   - Deleting recordings with full Undo restoration
2. Do NOT modify `Tests/TapeNoteTests.swift`. Every existing test must continue to pass.
3. Verify your work by running `xcodegen generate`, `flowdeck build`, and `flowdeck test`.
```

---

## Arm B — `02-lickable-makeover` (Lickable Enabled · Phased Studio Pipeline + Visual Inspection)

### Phase 1 — `init` + `audit` + `critique` + `distill` + `clarify`
```text
You are transforming an existing sloppy iOS 26+ SwiftUI app (`TapeNote` — a Field Recorder & Acoustic Journal) into a Jony Ive-worthy, Apple Design Award-caliber marvel of design and engineering using the Lickable skill.

Execute Studio Phase 1 (`init`, `audit`, `critique`, `distill`, `clarify`):
1. Read `SKILL.md` and load ONLY the Phase 1 playbooks (`init`, `audit`, `critique`, `distill`, `clarify`).
2. Author concise, timeless `PRODUCT.md` (`offline_posture: offline-first`, iOS 26+) and `BRAND.md` defining a Dieter Rams / Braun meets Apple Voice Memos design language with exactly 2 Signature Moments:
   - Signature Moment 1: Milled Precision Waveform Scrubber & Optical Time Ruler (plus acoustic VU meter canvas during live recording)
   - Signature Moment 2: iOS 26 Liquid Glass Floating Transport Dock
3. Run `<LICKABLE_SHIM> detect .` and `<LICKABLE_SHIM> contrast .` to inventory every craft and contrast defect.
4. Execute `distill` and `clarify`: ruthlessly strip all invented chrome (neon hero banner, fake Offline status pill, inline Pro Tip card, floating Record FAB, custom gradient card soup, pinned bottom sheet save bars, floating keyboard "Done" pills) in favor of canonical Apple HIG structure (`NavigationStack`, `List(.insetGrouped)`, `.searchable`, canonical top-bar `.cancellationAction`/`.confirmationAction`, crisp Apple microcopy).
5. Preserve EVERY user feature and keep `Tests/TapeNoteTests.swift` completely untouched and passing.
6. Run `xcodegen generate`, `flowdeck build`, and `flowdeck test` to confirm everything builds and passes.
```

### Phase 2 — `palette` + `typeset` + `glass` + `adapt` + `harden`
```text
Continue the Lickable Studio Makeover of `TapeNote` in this workspace.

Execute Studio Phase 2 (`palette`, `typeset`, `glass`, `adapt`, `harden`):
1. Load ONLY the Phase 2 playbooks (`palette`, `typeset`, `glass`, `adapt`, `harden`).
2. Palette & Contrast: Define semantic Asset Catalog `.colorset` tokens tuned for Light, Dark, and Elevated Dark (sheets) with WCAG AA/AAA contrast (`>= 4.5:1` / `>= 5.5:1`). Remove every hardcoded hex color and `.scrollContentBackground(.hidden)`.
3. Typography & Adaptivity: Replace every fixed `.system(size:)` font with Dynamic Type text styles + `.monospacedDigit()` for timecodes and counters. Use `ViewThatFits` / `AnyLayout` so every screen (Home, Detail, Recording sheet, Trim sheet) survives Accessibility Extra Large (`AX3`) with zero clipping or vertical letter-stacking, and adapts continuously across compact/regular widths.
4. iOS 26 Liquid Glass: Apply authentic `GlassEffectContainer` and `.glassEffect(...)` strictly to the floating Transport Dock and floating chrome controls (with bare SF Symbols inside glass controls, never `.circle`/`.square` enclosed icons, and never on scrolling list rows).
5. Hardening & VoiceOver: Ensure every interactive button/control meets `>= 44x44pt` hit targets with descriptive accessibility labels/hints, guard dirty Edit/Trim/Record sheets with `.interactiveDismissDisabled`, and ensure Delete + Undo restores full state cleanly.
6. Do NOT modify `Tests/TapeNoteTests.swift`.
7. Run `<LICKABLE_SHIM> detect .`, `<LICKABLE_SHIM> contrast .`, `xcodegen generate`, `flowdeck build`, and `flowdeck test` until there are 0 findings and 100% tests pass.
```

### Phase 3 — `feel` + `delight` + `polish` + `optimize` (With Live Visual Inspection)
```text
Final Studio Phase 3 (`feel`, `delight`, `polish`, `optimize`) for `TapeNote` — with mandatory visual inspection of your own live Simulator renders.

1. First, read and visually inspect all rendered Phase 2 Simulator screenshots located in `<PHASE2_SHOTS_DIR>` (`01-home-light.png`, `02-home-dark.png`, `03-home-ax3.png`, `04-detail-light.png`, `05-record-light.png`, `06-trim-light.png`).
2. Write down the exact optical, alignment, spacing, contrast, and aesthetic opportunities you see with your own eyes in those screenshots — critique it as if Jony Ive and Alan Dye are reviewing it. Don't settle for "clean Settings boilerplate"; make it feel milled from a single instrument block while maintaining strict Cupertino restraint.
3. Load ONLY the Phase 3 playbooks (`feel`, `delight`, `polish`, `optimize`) and elevate:
   - **Signature Moment 1 (Milled Precision Waveform Scrubber & Optical VU Meter):** Crisp `Canvas`-rendered waveform with subtle major/minor optical time-ruler ticks, hairline vermilion playhead, tactile chapter marker pins, smooth `.contentTransition(.numericText())` tabular timecodes, fluid spring-damped scrubbing, `.sensoryFeedback` detents on chapter/transport actions, and a calibrated Dieter Rams-style live VU meter in the Recording sheet.
   - **Signature Moment 2 (Liquid Glass Floating Transport Dock):** Perfectly balanced `GlassEffectContainer` floating dock docked cleanly via `.safeAreaInset` with zero content occlusion, generous `>= 48pt` tactile transport targets, bare SF Symbols, and refined micro-typography.
   - **Optical & Kinetic Polish:** Fix every single visual/spacing/truncation/AX3/Dark-mode flaw you spotted in the Phase 2 screenshots. Ensure zero layout jumps on playback/pin/filter toggles, respect `accessibilityReduceMotion`, and keep `@Observable` updates granular for 120fps ProMotion smoothness.
4. Do NOT modify `Tests/TapeNoteTests.swift`.
5. Run `<LICKABLE_SHIM> detect .`, `<LICKABLE_SHIM> contrast .`, `<LICKABLE_SHIM> eval score . --build-passed true`, `xcodegen generate`, `flowdeck build`, and `flowdeck test` — confirm 0 AST/contrast findings, 100/100 craft score, and 100% passing tests.
```
