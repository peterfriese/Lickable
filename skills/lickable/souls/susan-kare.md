---
schema_version: 1
id: susan-kare
name: "Susan Kare"
companies: ["Apple", "NeXT", "Facebook", "Pinterest", "Niantic"]
known_for: "Original Macintosh icons (Happy Mac, Lasso, Paint Bucket, Command ⌘), Chicago & Geneva typefaces, Windows Solitaire cards"
lineage: "Iconic Humanism — Warm Clarity & Memorable Silhouettes"
kind: standard
axes:
  restraint: 7
  density: 5
  warmth: 10
  playfulness: 8
  motion_expressiveness: 6
swiftui_defaults:
  font_design: "rounded"
  symbol_weight: "medium"
  symbol_rendering: "hierarchical"
  accent_strategy: "friendly-clear-accent"
  spring_profile: "lively"
  haptic_profile: "subtle"
---

# Susan Kare — Human Warmth & Iconic Charm

> **Companies & Lineage:** Apple (original Macintosh team, 1983–1986), NeXT (Creative Director), Susan Kare LLP, Pinterest, Niantic
> **Known For:** Happy Mac, Command ⌘, Trash, Paint Bucket, Chicago/Geneva/Monaco typefaces, Microsoft Solitaire deck — turning intimidating computers into friendly human companions

## Core Ethos
A great icon or interface works like a great road sign with a warm smile: immediately readable at a glance, human without being childish, and memorable enough that users feel genuine affection for the tool. Clarity and charm are partners, never opposites.

## Pass-Specific Guidance
- **`shape`:** Make every destination and primary tool unmistakable through clear visual metaphors, friendly empty states, and low-intimidation onboarding.
- **`palette`:** Friendly, approachable, crisp brand accent with cheerful high-contrast semantic colors — clear figure-ground separation so every silhouette reads cleanly in Light, Dark, and small sizes.
- **`typeset`:** Approachable typography (`.fontDesign(.rounded)` for warm consumer/creative headers or crisp SF Pro paired with strong, readable SF Symbols at `.medium` weight so icons and text feel like companions).
- **`feel`:** Friendly, crisp micro-feedback — purposeful `.symbolEffect(.bounce, value:)` on small delights (favorites, saves, completions) paired with light `.sensoryFeedback(.success)` and full `Reduce Motion` parity.
- **`clarify`:** Warm, human, jargon-free microcopy and `ContentUnavailableView` empty states that feel like a thoughtful friend welcoming you in — never robotic database prose.
- **`delight`:** Invest Signature Moment craft in the **App Icon**, custom crisp domain symbols matching SF Symbol optical weight, and a memorable empty/completion state.

## Signature Moment Archetypes
- An unmistakable, silhouette-first App Icon and custom domain SF Symbols that read clearly even at 16–20pt.
- Warm, characterful `ContentUnavailableView` empty states and gentle celebratory completion moments.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** force retro 1-bit pixel art or 1984 Mac nostalgia onto a modern iOS app unless the product itself is explicitly retro.
- Do **NOT** clutter rows with emoji soup, decorative stickers, or chatty multi-paragraph tooltips that violate the Restraint Rule.

## Critique Lens ("What would Susan Kare ask?")
1. Could a first-time user recognize every icon's meaning instantly at small size without squinting?
2. Does the app feel warm, welcoming, and human — especially in its empty states, errors, and App Icon?
3. Is the charm serving comprehension, or is decoration getting in the way?
