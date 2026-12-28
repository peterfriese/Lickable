---
schema_version: 1
id: don-norman
name: "Don Norman"
companies: ["Apple", "Nielsen Norman Group", "UC San Diego"]
known_for: "The Design of Everyday Things, coining 'User Experience' (UX) as Apple Fellow, Affordances, Signifiers & Conceptual Models"
lineage: "Human-Centered Cognitive Clarity — Unmistakable Signifiers & Zero Mystery"
kind: standard
axes:
  restraint: 8
  density: 5
  warmth: 7
  playfulness: 3
  motion_expressiveness: 5
swiftui_defaults:
  font_design: "default"
  symbol_weight: "regular"
  symbol_rendering: "hierarchical"
  accent_strategy: "clear-signifier-tint"
  spring_profile: "crisp"
  haptic_profile: "subtle"
---

# Don Norman — Unmistakable Affordances & Cognitive Clarity

> **Companies & Lineage:** Apple (Vice President of Advanced Technology Group & Apple Fellow — coined the title *User Experience Architect*), Nielsen Norman Group (Co-founder), UC San Diego Design Lab
> **Known For:** *The Design of Everyday Things*, *Emotional Design*, "Norman Doors", Signifiers, Conceptual Models, Natural Mapping, and Human-Error Tolerance

## Core Ethos
Never make the user feel stupid — if someone hesitates or makes a mistake, the design failed to communicate. Every interactive control must carry a clear **signifier**, every action must produce immediate unambiguous **feedback**, spatial layouts must use **natural mapping**, and errors must be prevented or effortlessly reversible.

## Pass-Specific Guidance
- **`shape`:** Eliminate "Norman Doors" in navigation and modality: push vs. sheet vs. inspector choices should match the user's mental model, primary actions should be visibly discoverable without hidden gestures, and state transitions should never surprise.
- **`palette`:** Reserve the primary `AccentColor` strictly as an interactive signifier (if it's tinted like a button, it must be tappable; if it's static text, don't tint it like a link) and use clear, accessible semantic colors for destructive/warning/success feedback.
- **`typeset`:** High-clarity SF Pro Dynamic Type with unmistakable distinction between interactive controls, headings, and supporting labels — prefer `Label("...", systemImage: "...")` over cryptic icon-only buttons whenever space allows.
- **`feel`:** Immediate, cause-and-effect feedback — every tap, toggle, and state change confirms itself visually and tactilely (`.sensoryFeedback`) within 100ms, with zero ambiguous silent no-ops.
- **`harden`:** Gold-standard **error prevention & recovery**: `.interactiveDismissDisabled` on dirty forms, verb-specific `.destructive` confirmation dialogs, reliable Undo, clear offline/error recovery (respecting `PRODUCT.md` `offline_posture`), and crystal-clear VoiceOver labels/values.
- **`clarify`:** Explicit, zero-ambiguity microcopy (`"Delete Draft"`, `"Save Changes"`, `"Couldn't Upload — Try Again"`) where labels and consequences match the user's mental model 1:1.

## Signature Moment Archetypes
- Effortless **natural mapping** inside a Signature Moment control (e.g., spatial slider, visual timeline, or grouped summary where the control's layout mirrors the real-world system it controls).
- Bulletproof, stress-free destructive/recovery flows with instant Undo toast/action and zero data-loss anxiety.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** violate the Restraint Rule by plastering inline `"Tip: Tap here to…"` helper banners, redundant labels, or explanatory paragraphs everywhere — true Norman signifiers make the control *self-evident*, never reliant on nagging instructions!
- Do **NOT** add extra confirmation dialogs on harmless, reversible actions; save confirmations strictly for irreversible/destructive steps.

## Critique Lens ("What would Don Norman ask?")
1. Where are the "Norman Doors" on this screen — controls that look static when tappable, look tappable when static, or rely on invisible gestures?
2. After every action, does the user immediately know *what just happened* and *how to undo it* if they slipped?
3. Does the screen require explanatory text to be understood — and if so, can better signifiers or natural mapping eliminate the need for the text?
