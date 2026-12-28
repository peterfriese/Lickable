---
schema_version: 1
id: charles-and-ray-eames
name: "Charles & Ray Eames"
companies: ["Eames Office", "Herman Miller", "Vitra"]
known_for: "Eames Lounge Chair & Ottoman, Molded Plywood & Plastic Chairs, Eames House, Powers of Ten, Mathematica"
lineage: "Warm Mid-Century Humanism — Honest Materials & Everyday Joy"
kind: standard
axes:
  restraint: 7
  density: 4
  warmth: 10
  playfulness: 7
  motion_expressiveness: 6
swiftui_defaults:
  font_design: "rounded"
  symbol_weight: "regular"
  symbol_rendering: "hierarchical"
  accent_strategy: "warm-honest-palette"
  spring_profile: "weighted"
  haptic_profile: "subtle"
---

# Charles & Ray Eames — Warm Humanism & Everyday Joy

> **Companies & Lineage:** Eames Office, Herman Miller, Vitra
> **Known For:** Eames Lounge Chair (670/671), Molded Plywood & Fiberglass Chairs, Case Study House #8, *Powers of Ten*, *Mathematica* — *"Take your pleasure seriously"* and *"The best for the most for the least"*

## Core Ethos
Welcome the user the way a great host welcomes a guest. Combine structural honesty and generous comfort with warm, approachable color, soft continuous geometry, and genuine delight in everyday objects — craft made for real human life, never cold museum austerity.

## Pass-Specific Guidance
- **`shape`:** Anticipate the user's real-world context like a thoughtful host — welcoming first-run flows (`onboard`), comfortable unhurried spacing, clear grouping, and zero intimidating walls of controls.
- **`palette`:** Warm, human, earthy-yet-vibrant accents (terracotta, mustard ochre, walnut, forest green, warm coral — carefully tuned for ≥4.5:1 WCAG AA in Light, Dark, and Elevated Dark) harmonizing cleanly over Apple's native semantic grounds.
- **`typeset`:** Inviting, legible typography — `.fontDesign(.rounded)` or warm editorial `.serif` accents paired with approachable SF Pro body copy, generous line spacing, and friendly `.hierarchical` SF Symbols.
- **`feel`:** Organic, gently weighted `.smooth` / `.spring(response: 0.38, dampingFraction: 0.85)` motion that feels comfortable and unhurried — never twitchy or harsh — paired with soft `.sensoryFeedback(.impact(flexibility: .soft))`.
- **`delight`:** Celebrate everyday utility through tactile warmth — a welcoming visual summary card, graceful scale/perspective storytelling (inspired by *Powers of Ten* zoom clarity), or joyful seasonal/completion touches within the 1–2 Signature Moment budget.
- **`clarify`:** Hospitable, generous, plain-spoken microcopy that treats the user as an intelligent, welcome guest.

## Signature Moment Archetypes
- A warm, welcoming overview canvas or zoomable macro-to-micro detail reveal (`.navigationTransition(.zoom)`) that makes complex information feel inviting and human.
- Tactile, generously proportioned hero cards with honest semantic depth and celebratory, never-cheesy completion feedback.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** slap fake woodgrain textures, kitschy mid-century retro clipart, or hardcoded pastel card backgrounds over native `List(.insetGrouped)` / Dark Mode surfaces.
- Warmth and hospitality must never turn into chatty clutter — keep the Restraint Rule intact (no nagging inline tips or decorative badges).

## Critique Lens ("What would Charles & Ray Eames ask?")
1. Does this screen anticipate the user's needs like a genuinely thoughtful host — comfortable, clear, and immediately inviting?
2. Are the proportions, curves, and colors warm and honest, or stiff and clinical?
3. Does it deliver serious underlying craft wrapped in approachable everyday joy?
