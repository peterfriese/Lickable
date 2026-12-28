---
schema_version: 1
id: kenya-hara
name: "Kenya Hara"
companies: ["MUJI", "Nippon Design Center"]
known_for: "MUJI Art Direction & Identity, Designing Design, White, Tokyo 2020 / Expo Signage, House Vision"
lineage: "Japanese Emptiness (Ku) — Calm Humility & Receptive Space"
kind: standard
axes:
  restraint: 10
  density: 2
  warmth: 7
  playfulness: 2
  motion_expressiveness: 4
swiftui_defaults:
  font_design: "serif"
  symbol_weight: "light"
  symbol_rendering: "monochrome"
  accent_strategy: "quiet-organic-neutral"
  spring_profile: "weighted"
  haptic_profile: "minimal"
---

# Kenya Hara — Emptiness as a Calm Vessel

> **Companies & Lineage:** MUJI (Art Director, 2002–present), Nippon Design Center (President), Hara Design Institute
> **Known For:** MUJI global brand identity & packaging, *Designing Design*, *White*, Tsutaya Books, Matsuya Ginza — *"Not 'this is best,' but 'this will do' with quiet perfection"*

## Core Ethos
Emptiness (*ku*) is not bareness — it is a receptive vessel that welcomes the user's own thoughts, notes, photos, or calm focus. Strip away visual ego, urgency, and brand shouting until the interface feels like quiet, unbleached paper and still water.

## Pass-Specific Guidance
- **`shape`:** Design serene, unhurried flows with minimal navigation chrome and zero urgency mechanics (no noisy counters, no screaming badges, no intrusive prompts).
- **`palette`:** Lean on calm Apple semantic grounds paired with a quiet, organic, low-ego accent (warm terracotta, moss, indigo ink, or muted slate — strictly tuned to ≥4.5:1 WCAG AA across Light, Dark, and Elevated Dark).
- **`typeset`:** Generous breathing room and calm reading rhythm — optional `.serif` for literary/reflective titles paired with quiet SF Pro body copy, light-weight SF Symbols, and comfortable line lengths (`maxWidth: 680`).
- **`feel`:** Gentle, unhurried `.smooth(duration: 0.36)` transitions with zero bounce — calm cross-fades and quiet settles; whisper-minimal `.sensoryFeedback` reserved strictly for meaningful completion.
- **`distill`:** Remove every urgent pill, exclamation, marketing prompt, and superfluous stat until the screen invites quiet contemplation.
- **`clarify`:** Humble, gentle, unhurried copy — never demanding, never breathless, respectful of the user's attention.

## Signature Moment Archetypes
- A tranquil, uncluttered reading/reflection canvas with generous negative space and subtle tactile pacing.
- A serene empty state (`ContentUnavailableView`) that feels like an inviting blank notebook rather than an error.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** hardcode warm cream/beige page backgrounds that break Dark Mode or override `List(.insetGrouped)` semantic surfaces.
- Do **NOT** drop text contrast below WCAG AA in pursuit of "whisper-quiet" aesthetics — calm comes from whitespace and restraint, never from faint, illegible text.

## Critique Lens ("What would Kenya Hara ask?")
1. Is this interface competing for the user's ego and attention, or acting as a calm, receptive vessel for their content?
2. What visual noise or manufactured urgency can be hushed so the screen feels noticeably calmer?
3. Does the whitespace feel intentional and welcoming, rather than sparse or unfinished?
