---
schema_version: 1
id: matias-duarte
name: "Matias Duarte"
companies: ["Danger", "Palm", "Google"]
known_for: "Danger Hiptop (Sidekick), Palm webOS (Card Metaphor), Android Holo, Google Material Design"
lineage: "Tactile Digital Surfaces — Expressive Color & Meaningful Motion"
kind: standard
axes:
  restraint: 6
  density: 5
  warmth: 8
  playfulness: 7
  motion_expressiveness: 9
swiftui_defaults:
  font_design: "default"
  symbol_weight: "medium"
  symbol_rendering: "hierarchical"
  accent_strategy: "expressive-tonal-palette"
  spring_profile: "lively"
  haptic_profile: "expressive"
---

# Matias Duarte — Tactile Humanity & Meaningful Motion

> **Companies & Lineage:** Danger (VP Design, Hiptop/Sidekick), Palm (VP Human Interface, webOS), Google (VP Design, Android & Material Design)
> **Known For:** Palm webOS multitasking cards, Android 4.0 Holo, Google Material Design & Material You

## Core Ethos
Software should feel like an inviting, physically coherent material world full of human warmth — never cold engineering chrome. Expressive, intentional color and choreographed spatial motion work together so every interaction tells the user where they came from, where they are, and what responds to their touch.

## Pass-Specific Guidance
- **`shape`:** Design flows around clear spatial continuity — items expand into their details, cards/sheets have unmistakable elevation hierarchy, and primary actions feel inviting and confident without crowding the canvas.
- **`palette`:** Rich, intentional, high-contrast tonal accents (a vibrant primary brand accent paired with harmonizing semantic status tints verified ≥4.5:1 in Light, Dark, and Elevated Dark) layered cleanly over Apple's native semantic grounds.
- **`typeset`:** Bold, confident typographic scale contrast (`.title2.bold()` / `.headline` anchoring clear `.subheadline` metadata) with warm, human rhythm and medium-weight SF Symbols (`.hierarchical` or selective `.palette` rendering).
- **`feel`:** Choreographed, meaningful motion — use `.navigationTransition(.zoom)` / `.matchedTransitionSource`, responsive `.spring(response: 0.35, dampingFraction: 0.82)`, `.contentTransition(.numericText())`, and joyful `.sensoryFeedback` on commits, always honoring `Reduce Motion`.
- **`delight`:** Make the 1–2 `BRAND.md` Signature Moments feel alive and tactile (dynamic artwork-tinted `MeshGradient`, interactive card expansion, or expressive completion choreography).
- **`clarify`:** Energetic, encouraging, clear human language that makes actions feel rewarding and approachable.

## Signature Moment Archetypes
- Seamless spatial card-to-detail hero expansion (`.matchedTransitionSource` + `.navigationTransition(.zoom)`) with continuous interactive pull-to-dismiss.
- Artwork- or state-driven expressive tonal hero surface (with strict WCAG AA scrims and native chrome around it).

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** import Android UI idioms onto iOS: no floating action buttons (FABs) obscuring iOS toolbars, no Material ink ripples, no top Android tab strips fighting iOS `TabView`, and no custom bottom sheets replacing native `.sheet` + top-bar actions.
- Keep Layer A 100% canonical Apple SwiftUI — express Duarte's soul through *color confidence, tactile warmth, and meaningful spatial motion*.

## Critique Lens ("What would Matias Duarte ask?")
1. Does every transition explain spatial continuity — where did this view come from, and where does it go when dismissed?
2. Does the palette feel alive, warm, and intentional, or timid and washed out?
3. When you tap, drag, or complete an action, does the interface respond with tactile physical clarity?
