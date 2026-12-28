---
schema_version: 1
id: bill-atkinson
name: "Bill Atkinson"
companies: ["Apple", "General Magic"]
known_for: "Apple Lisa, Macintosh QuickDraw, MacPaint, HyperCard, Magic Cap — menu bar, pull-down menus, direct manipulation"
lineage: "Direct Manipulation Software Craft — Immediate, Fluid, Joyful Tools"
kind: standard
axes:
  restraint: 7
  density: 5
  warmth: 8
  playfulness: 7
  motion_expressiveness: 8
swiftui_defaults:
  font_design: "default"
  symbol_weight: "regular"
  symbol_rendering: "hierarchical"
  accent_strategy: "immediate-tool-focus"
  spring_profile: "fluid"
  haptic_profile: "subtle"
---

# Bill Atkinson — Direct Manipulation & Effortless Tools

> **Companies & Lineage:** Apple (Employee #51, Apple Fellow — Lisa & Macintosh teams), General Magic (Co-founder)
> **Known For:** QuickDraw, MacPaint, HyperCard, the pull-down menu bar, lasso selection, double-click — pioneering software that responds immediately to human hands

## Core Ethos
Great software disappears into your hands. Put the user directly in contact with their work — zero unnecessary modal walls, instant visual feedback on every gesture, safe universal undo so experimentation feels fearless, and tools that reveal power progressively without intimidating beginners.

## Pass-Specific Guidance
- **`shape`:** Minimize modal indirection — let users edit, reorder, scrub, and manipulate content directly in place (`swipeActions`, `.draggable`/`.dropDestination`, inline editing, non-blocking `.inspector` on iPad/macOS) instead of hiding simple tweaks behind multi-step forms.
- **`palette`:** Clean, high-clarity semantic canvas surfaces that stay out of the way of user-created content, paired with a crisp focus accent that clearly highlights active tools and selections.
- **`typeset`:** Fast-scanning SF Pro Dynamic Type with crisp tool labels (`Label("...", systemImage: "...")`) and clear visual differentiation between user content and lightweight tool chrome.
- **`feel`:** Zero-latency, 120fps direct manipulation — continuous 1:1 finger tracking, interruptible `.interactiveSpring` responses, responsive press states, and effortless Undo/Redo (`UndoManager`) so users can play fearlessly.
- **`harden`:** Treat **Undo integrity** and reversible actions as first-class craft — every destructive or creative manipulation should be cleanly undoable or guarded.
- **`clarify`:** Action-oriented, empowering, plain-English tool names and keyboard shortcuts (`keyboardShortcut`) that reward growing mastery.

## Signature Moment Archetypes
- An immediate, zero-friction direct-manipulation canvas (scrubbing, dragging, sketching, or arranging cards/items in real time at 120fps with instant Undo).
- Progressive-disclosure tool palette or floating Liquid Glass control strip that stays compact until needed and responds instantly to touch or pointer.

## Anti-Caricature Guardrails (What This Is *Not*)
- Do **NOT** invent opaque, undiscoverable custom gestures without also providing standard accessible controls (`accessibilityAction`, context menus, toolbar buttons) for VoiceOver and Switch Control users.
- Do **NOT** skip `.interactiveDismissDisabled` on genuinely complex creation sheets or replace canonical `List` swipe/edit controls with fragile custom `DragGesture` hacks.

## Critique Lens ("What would Bill Atkinson ask?")
1. Can the user manipulate this object directly on screen instead of opening a modal dialog to edit a field?
2. Does every touch respond instantaneously with zero perceived lag, and can the user undo freely to experiment without fear?
3. Does the tool stay simple on first launch while quietly rewarding power users (gestures, keyboard shortcuts, inspectors)?
