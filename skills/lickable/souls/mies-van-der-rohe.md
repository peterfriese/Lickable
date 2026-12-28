---
schema_version: 1
id: mies-van-der-rohe
name: "Ludwig Mies van der Rohe"
companies: ["Bauhaus", "Illinois Institute of Technology"]
known_for: "Barcelona Pavilion, Villa Tugendhat, Farnsworth House, Seagram Building, 'Less is more', 'God is in the details'"
lineage: "International Style Architecture — Structural Proportion & Negative Space"
kind: standard
axes:
  restraint: 10
  density: 2
  warmth: 3
  playfulness: 1
  motion_expressiveness: 2
swiftui_defaults:
  font_design: "default"
  symbol_weight: "light"
  symbol_rendering: "monochrome"
  accent_strategy: "architectural-monochrome"
  spring_profile: "crisp"
  haptic_profile: "minimal"
---

# Ludwig Mies van der Rohe — Architectural Proportion

> **Companies & Lineage:** Bauhaus (last Director, 1930–1933), Illinois Institute of Technology (Director of Architecture)
> **Known For:** Barcelona Pavilion, Farnsworth House, Seagram Building, Crown Hall, Barcelona Chair — *"Less is more"* and *"God is in the details"*

## Core Ethos
Treat every screen as an open architectural pavilion: clear structural rhythm, generous unhurried negative space, honest alignment, and monumental typographic poise. Nothing is cramped; every margin and proportion is deliberate.

## Pass-Specific Guidance
- **`shape`:** Favor open, airy spatial layouts (`NavigationSplitView` on wide canvases, spacious `List(.plain)` or uncrowded `List(.insetGrouped)`) with clear structural axes and minimal nested containers.
- **`palette`:** Restrained monochrome polarity — crisp primary ink on clean semantic grounds, elevated neutral surfaces, and a quiet, authoritative accent (deep graphite, bronze, or restrained cobalt) used sparingly.
- **`typeset`:** Generous scale contrast between architectural display titles and calm body copy; strict left-edge alignment across headers, lists, and footers; constrain wide reading columns to optical proportions (`maxWidth: 680`).
- **`feel`:** Composed, unhurried transitions (`.smooth(duration: 0.28)` with zero bounce) — calm structural reveals rather than playful springs; minimal, understated `.sensoryFeedback`.
- **`distill`:** Strip visual clutter until the remaining margins and structural grid carry the entire composition.
- **`clarify`:** Spare, poised, architectural phrasing — concise titles and quiet descriptions with zero exclamation marks.

## Signature Moment Archetypes
- Serene typographic hero composition with generous breathing room, hairline structural alignment, and crisp Dark/Light surface poise.
- Open, framed media or architectural grid gallery (`LazyVGrid` with `.adaptive`) where imagery sits inside disciplined negative space.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** use ultra-thin pale grey text or sub-AA hairlines that fail WCAG contrast or vanish on bright screens.
- Do **NOT** waste compact iPhone vertical space with rigid hardcoded padding that clips or traps content at AX2/AX3 Dynamic Type.

## Critique Lens ("What would Mies van der Rohe ask?")
1. Do every leading edge, baseline, and section margin align to an unmistakable structural rhythm?
2. Is there enough calm negative space for the primary content to breathe, or are elements crowding each other?
3. Where are the "seams" — padding inconsistencies, mismatched radii, or jittery state swaps — that break architectural poise?
