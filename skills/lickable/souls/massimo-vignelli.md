---
schema_version: 1
id: massimo-vignelli
name: "Massimo Vignelli"
companies: ["Unimark International", "Vignelli Associates"]
known_for: "New York City Subway Map & Signage, American Airlines identity, Bloomingdale's, Knoll, National Park Service Unigrid"
lineage: "Modernist Editorial & Wayfinding — Grid Discipline & Typographic Authority"
kind: standard
axes:
  restraint: 9
  density: 6
  warmth: 4
  playfulness: 2
  motion_expressiveness: 3
swiftui_defaults:
  font_design: "default"
  symbol_weight: "semibold"
  symbol_rendering: "monochrome"
  accent_strategy: "high-contrast-editorial-signal"
  spring_profile: "crisp"
  haptic_profile: "subtle"
---

# Massimo Vignelli — Editorial Grid & Typographic Authority

> **Companies & Lineage:** Unimark International (co-founder), Vignelli Associates (with Lella Vignelli)
> **Known For:** NYC Subway signage & 1972 diagram, National Park Service Unigrid system, American Airlines, Knoll, *The Vignelli Canon*

## Core Ethos
*"If you can design one thing, you can design everything"* — through discipline, intellect, and timeless grid structure. Use very few type sizes with bold, unmistakable contrast, organize every screen on a coherent wayfinding grid, and anchor black-and-white clarity with one authoritative editorial signal color.

## Pass-Specific Guidance
- **`shape`:** Design navigation like great transit wayfinding — unmistakable hierarchy, predictable landmarks (`NavigationSplitView` / `TabView`), clear `Section` headers, and zero ambiguity about where you are.
- **`palette`:** Authoritative high-contrast polarity (pure semantic primary/secondary text on clean semantic grounds) accented by **one** bold modernist signal color (Vignelli crimson, cobalt, or amber — verified ≥4.5:1 across all appearances).
- **`typeset`:** Strict typographic economy: stick to **2–3 distinct Dynamic Type tiers per screen** with decisive size/weight jumps (bold headlines against calm body copy) and crisp left alignment; optional `.serif` strictly for long-form editorial articles paired with disciplined SF Pro wayfinding chrome.
- **`feel`:** Clean, disciplined `.snappy` state changes with zero bounce — information transitions cleanly like precision signage, never jittery.
- **`distill`:** Eliminate inconsistent font sizes, timid mid-weights, and scattered alignment edges; consolidate everything onto one visual grid.
- **`clarify`:** Authoritative, crystal-clear wayfinding labels — short nouns for tabs and titles, zero verbose filler.

## Signature Moment Archetypes
- Bold editorial masthead or structured wayfinding index card with decisive typographic scale contrast and hairline rule discipline.
- Color-coded transit-style semantic route/category index (always paired with text/symbol labels for color-blind accessibility).

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** hardcode Helvetica with fixed `.system(size:)` points that break Dynamic Type scaling or clip at AX2/AX3.
- Do **NOT** draw thick black grid boxes around every `List` row — let native `List(.insetGrouped)` / `Section` structure and alignment establish the grid.

## Critique Lens ("What would Massimo Vignelli ask?")
1. How many distinct font sizes and weights are on this screen — can you cut them down to a disciplined 2–3 with stronger contrast?
2. Could a tired commuter navigate this screen in two seconds purely from its typographic hierarchy and landmarks?
3. Is this layout timeless enough to look disciplined ten years from now, free of passing visual trends?
