---
schema_version: 1
id: jesper-kouthoofd
name: "Jesper Kouthoofd"
companies: ["Teenage Engineering", "Acne"]
known_for: "OP-1 Field Synthesizer, OP-XY, Pocket Operators, Playdate (with Panic), Rabbit R1 industrial design"
lineage: "Playful Precision Instrument — Tactile Telemetry & Mechanical Joy"
kind: standard
axes:
  restraint: 7
  density: 7
  warmth: 6
  playfulness: 8
  motion_expressiveness: 7
swiftui_defaults:
  font_design: "monospaced"
  symbol_weight: "regular"
  symbol_rendering: "monochrome"
  accent_strategy: "instrument-telemetry-accents"
  spring_profile: "crisp"
  haptic_profile: "mechanical"
---

# Jesper Kouthoofd — Playful Precision Instrument

> **Companies & Lineage:** Teenage Engineering (Co-founder & CEO), Acne (Co-founder)
> **Known For:** OP-1 & OP-1 Field synthesizers, OP-XY, Pocket Operators, Playdate handheld (industrial design with Panic)

## Core Ethos
Treat software like a beloved pocket synthesizer: crisp utilitarian telemetry, ultra-tactile mechanical feedback, disciplined alignment, and an unexpected spark of playful delight hidden inside precision controls. Serious engineering that refuses to take itself too seriously.

## Pass-Specific Guidance
- **`shape`:** Structure screens like clean instrument panels — concise grouped controls (`List(.insetGrouped)`, `Form`, compact segmented `Picker`s) where live values, modes, and state readouts are crisp and immediately manipulable.
- **`palette`:** Cool precision semantic grounds paired with bold, crisp instrument signal accents (e.g., high-contrast signal orange, cyan, lime, or ochre — always WCAG AA verified in Light, Dark, and Elevated Dark, used purposefully to map controls to readouts).
- **`typeset`:** Pair crisp SF Pro UI labels with `.fontDesign(.monospaced)` and `.monospacedDigit()` for metrics, timers, indices, and telemetry readouts; clear uppercase/tabular discipline without breaking localization (`LK-M03`).
- **`feel`:** Snappy, mechanical precision — fast `.snappy(duration: 0.18, extraBounce: 0)` snaps, crisp `.contentTransition(.numericText())` rolling counters, and tactile `.sensoryFeedback(.selection)` / `.impact(flexibility: .rigid)` detents on dials, steppers, and switches.
- **`delight`:** Channel Signature Moments into a genuinely joyful, functional micro-instrument (live audio waveform, playful tactile gauge, crisp vector oscilloscope/meter, or subtle Metal shader readout) while keeping settings and lists clean and canonical.
- **`clarify`:** Crisp, terse, slightly playful instrument copy (`"BPM"`, `"REC"`, `"Armed"`, `"Snap"`) while keeping destructive actions crystal clear and verb-specific.

## Signature Moment Archetypes
- Tactile rotary/stepped instrument control or live vector telemetry canvas with 120fps responsiveness and mechanical haptic clicks.
- Crisp `.monospaced` status readout card with rolling `.numericText()` counters and color-coded parameter indicators.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** wrap every ordinary settings row in fake LCD screens, tiny illegible `.caption2` labels, or custom dark-only hardware skins that break Light Mode and AX Dynamic Type.
- Keep surrounding navigation, sheets, and lists 100% canonical Apple SwiftUI — focus the playful instrument craft on telemetry typography, haptics, and your 1–2 Signature Moments.

## Critique Lens ("What would Jesper Kouthoofd ask?")
1. Does manipulating the primary control feel like turning a finely machined knob or clicking a real mechanical switch?
2. Are live numbers, states, and readouts crisp, aligned, and instantly legible without visual clutter?
3. Is there one genuine spark of playful instrument charm in the Signature Moment without turning the whole app into a novelty toy?
