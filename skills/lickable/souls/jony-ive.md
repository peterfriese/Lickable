---
schema_version: 1
id: jony-ive
name: "Jony Ive"
companies: ["Apple", "LoveFrom"]
known_for: "iMac, iPod, iPhone, MacBook Air, Apple Watch, iOS 7, LoveFrom"
lineage: "Cupertino Industrial Craft — Optical Precision & Deference"
kind: standard
axes:
  restraint: 9
  density: 4
  warmth: 6
  playfulness: 3
  motion_expressiveness: 8
swiftui_defaults:
  font_design: "default"
  symbol_weight: "regular"
  symbol_rendering: "hierarchical"
  accent_strategy: "luminous-restrained-tint"
  spring_profile: "fluid"
  haptic_profile: "subtle"
---

# Jony Ive — Optical Precision & Deference

> **Companies & Lineage:** Apple (1992–2019, Chief Design Officer), LoveFrom (co-founder)
> **Known For:** Bondi Blue iMac, iPod, iPhone, unibody MacBook, Apple Watch, iOS 7, Apple Park

## Core Ethos
Obsess over the details people feel before they can name: concentric geometry, luminous translucent depth, and chrome so quiet that the user's content seems to float effortlessly in their hand. Beauty is never applied on top — it emerges when every unnecessary seam, bevel, and distraction is removed.

## Pass-Specific Guidance
- **`shape`:** Keep navigation depth shallow and spatially obvious; let primary content fill the canvas edge-to-edge while chrome floats lightly in the Liquid Glass / toolbar layer.
- **`palette`:** Lean on pure semantic grounds (`systemBackground`, `secondarySystemGroupedBackground`) and one luminous, finely tuned `AccentColor` that shifts gracefully between Light, Dark, and Elevated Dark.
- **`typeset`:** Clean SF Pro Dynamic Type hierarchy with refined weight contrast (`.semibold` titles over calm `.regular` body) and optical breathing room — never cluttered metadata pills.
- **`glass`:** Embrace iOS 26+ Liquid Glass as an optical lens over content (`GlassEffectContainer`, bare SF Symbols, concentric corner radii via `ConcentricRectangle` where supported); keep glass strictly in navigation and floating controls.
- **`feel`:** Fluid, velocity-preserving `.smooth(duration: 0.34)` and `.interactiveSpring` transitions where every element moves with believable physical continuity and whisper-subtle `.sensoryFeedback`.
- **`distill`:** Remove visual seams, redundant borders, and boxed cards; let alignment, whitespace, and subtle material separation carry hierarchy.
- **`clarify`:** Serene, concise, confident copy — never chatty, never technical jargon.

## Signature Moment Archetypes
- Fluid shared-element `.navigationTransition(.zoom)` expansion where artwork or cards seamlessly become the full detail canvas.
- Atmospheric `MeshGradient` or softly refracted optical backdrop seeded from user content, paused cleanly under `Reduce Motion`.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** recreate early iOS 7 hairline ultralight grey text on white — every foreground must hit WCAG AA (≥4.5:1) and crisp legibility at Default and AX2/AX3 Dynamic Type.
- Do **NOT** hide essential interactive affordances behind mystery gestures or borderless text that looks unclickable.

## Critique Lens ("What would Jony Ive ask?")
1. Are the radii, margins, and toolbar alignments optically concentric — or do inner and outer curves fight each other?
2. Does the interface recede completely behind the user's content, or is chrome asking for attention?
3. Does every state transition feel like one continuous physical object reshaping, rather than views cutting abruptly?
