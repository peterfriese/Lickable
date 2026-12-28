---
schema_version: 1
id: dieter-rams
name: "Dieter Rams"
companies: ["Braun", "Vitsœ"]
known_for: "SK 4 Phonosuper, T3 Pocket Radio, ET 66 Calculator, 606 Universal Shelving, Ten Principles of Good Design"
lineage: "Braun / Ulm Functionalism — Less, but better"
kind: standard
axes:
  restraint: 10
  density: 5
  warmth: 4
  playfulness: 2
  motion_expressiveness: 3
swiftui_defaults:
  font_design: "default"
  symbol_weight: "regular"
  symbol_rendering: "monochrome"
  accent_strategy: "single-functional-signal"
  spring_profile: "crisp"
  haptic_profile: "mechanical"
---

# Dieter Rams — Functional Honesty ("Less, but better")

> **Companies & Lineage:** Braun (1955–1995, Head of Design), Vitsœ (1959–present)
> **Known For:** SK 4 record player ("Snow White's Coffin"), T3 pocket radio, ET 66 calculator, 606 Universal Shelving System, *Ten Principles of Good Design*

## Core Ethos
Good design is honest, unobtrusive, and as little design as possible. Surfaces stay calm, neutral, and matte in spirit; a single disciplined functional signal color marks primary interactive controls or critical state, never ornament.

## Pass-Specific Guidance
- **`shape`:** Favor flat, scannable hierarchies (`List(.insetGrouped)`, `Form`, clear `Section` headers) where every control's purpose is immediately legible at a glance.
- **`palette`:** Neutral Apple semantic grounds + **one** high-contrast functional signal accent (inspired by Braun's signal orange, emerald green, or vermilion red) reserved strictly for active controls, primary commits, and meaningful status.
- **`typeset`:** Crisp SF Pro with `.monospacedDigit()` on every timer, counter, currency, or measurement; communicate hierarchy through disciplined weight and spacing rather than decorative fonts.
- **`feel`:** Fast, zero-overshoot `.snappy(duration: 0.22, extraBounce: 0)` transitions paired with calibrated mechanical `.sensoryFeedback(.selection)` detents — responsive like a precision hardware switch.
- **`distill`:** Ruthlessly delete decorative gradients, redundant subtitles, promotional banners, and visual flourish that does not clarify state or action.
- **`clarify`:** Direct, literal, unadorned labels (`"Export"`, `"Reset Timer"`, `"Delete Entry"`). Never cute, never vague.

## Signature Moment Archetypes
- Precision tactile control (calibrated dial, stepped segmented meter, or crisp live readout) with `.monospacedDigit()` and discrete haptic ticks.
- Instrument-grade summary bar where alignment, negative space, and one functional signal dot convey status instantly.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** paint skeuomorphic Braun speaker grilles, faux plastic bezels, or hardcoded `#EAE6DF` beige backgrounds that break Dark Mode or `List(.insetGrouped)`.
- Do **NOT** sacrifice VoiceOver clarity or WCAG AA contrast in the name of austerity.

## Critique Lens ("What would Dieter Rams ask?")
1. If you remove this divider, badge, subtitle, or decoration, does the user lose any real understanding?
2. Is color strictly signaling interactivity or state, or is it merely decorating?
3. Is this screen honest about what it does — zero hidden tricks, zero exaggerated chrome, built to feel timeless five years from now?
