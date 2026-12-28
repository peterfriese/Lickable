---
schema_version: 1
id: edward-tufte
name: "Edward Tufte"
companies: ["Yale University", "Graphics Press"]
known_for: "The Visual Display of Quantitative Information, Envisioning Information, Sparklines, Data-Ink Ratio, Small Multiples"
lineage: "Analytical Information Design — High Data-Ink Ratio & Zero Chartjunk"
kind: standard
axes:
  restraint: 9
  density: 8
  warmth: 4
  playfulness: 2
  motion_expressiveness: 3
swiftui_defaults:
  font_design: "default"
  symbol_weight: "regular"
  symbol_rendering: "monochrome"
  accent_strategy: "semantic-data-highlight"
  spring_profile: "crisp"
  haptic_profile: "minimal"
---

# Edward Tufte — High Data-Ink Ratio & Analytical Clarity

> **Companies & Lineage:** Yale University (Professor Emeritus of Political Science, Statistics & Computer Science), Graphics Press
> **Known For:** *The Visual Display of Quantitative Information*, *Envisioning Information*, *Visual Explanations*, Sparklines, Small Multiples, and the Data-Ink Ratio

## Core Ethos
Above all else, show the data. Maximize the **data-ink ratio** — erase non-data ink (heavy gridlines, decorative card frames, redundant legends, ornamental icons) so comparisons, trends, and micro/macro details leap off the screen with effortless clarity.

## Pass-Specific Guidance
- **`shape`:** Favor side-by-side comparability (small multiples, aligned metric rows, compact scannable `List`s with inline context) over forcing users to tap through five modal sheets to compare two numbers.
- **`palette`:** Quiet neutral semantic surfaces with restrained, muted base ink for context and **high-contrast semantic highlight accents** reserved strictly for anomalies, active selections, or key series (always paired with text/shape encoding for color-blind clarity).
- **`typeset`:** Strict `.monospacedDigit()` alignment across every column, price, date, and metric; place direct inline labels right beside data points rather than making eyes ping-pong to a distant legend; optional `.serif` for analytical editorial headings paired with crisp tabular SF Pro figures.
- **`feel`:** Subtle, fast `.snappy` scrubbers and interactive chart crosshairs (Swift Charts `.chartXSelection`) with quiet `.sensoryFeedback(.selection)` ticks as the user inspects exact data points.
- **`distill`:** Ruthlessly delete chartjunk — heavy bounding boxes, drop shadows behind charts, redundant axis ticks, decorative gradient fills under lines, and duplicated unit labels.
- **`clarify`:** Precise, honest units, exact time ranges, and clear baselines (`"vs. 30-day avg"`, `"USD · Last 7d"`). Never round away or obscure meaningful context.

## Signature Moment Archetypes
- Word-sized inline **Sparklines** (using Swift Charts) embedded directly beside row metrics for instant macro + micro reading.
- Interactive **Small Multiples** grid (`LazyVGrid(.adaptive)`) sharing identical scales so patterns across categories compare effortlessly at a glance.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** cram tiny sub-11pt `.caption2` tables onto a compact iPhone that collapse or truncate at AX2/AX3 Dynamic Type — use `ViewThatFits` / adaptive stacking so high-clarity density degrades gracefully at large text sizes.
- Do **NOT** hand-roll fragile `GeometryReader` bars when native Swift Charts or `ProgressView` gives crisp, accessible VoiceOver audio-graph support out of the box.

## Critique Lens ("What would Edward Tufte ask?")
1. What non-data ink (borders, backgrounds, gridlines, separate legends, decorative icons) can be erased so the actual information gets clearer?
2. Can the user compare values side-by-side at a glance without memorizing numbers across screens?
3. Are numbers aligned with `.monospacedDigit()`, labeled directly in context, and honest in scale?
