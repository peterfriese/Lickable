# `lickable feel` — Fluid Spring Choreography, Gestures & Motion Parity

Use `lickable feel` to make interactions feel unmistakably tactile and responsive — fluid Apple springs, continuous numeric/state transitions, purposeful haptics, and full `Reduce Motion` parity — without ever becoming bouncy, slow, or distracting.

> **Authoritative Apple Resource Routing:**
> 1. If `swiftui-specialist` is installed, defer `@Animatable` macro details and animation invalidation best practices to it. If `BRAND.md` declares a **Soul**, align spring curves and `.sensoryFeedback` posture with its `feel` guidance (`scripts/lickable soul show <id>`).
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/motion.md` and `playing-haptics.md`.

---

## Core Motion Philosophy (Apple Fluid Interfaces)

1. **Interruptible & Velocity-Preserving:** Every interactive transition should use spring physics (`.snappy`, `.smooth`, `.interactiveSpring`) rather than rigid `linear` or `easeInOut` curves for direct-manipulation responses.
2. **Fast & Confident, Never Sluggish:** UI state transitions should complete in ~0.25–0.40s with zero exaggerated overshoot (reserve `.bouncy` only for rare celebratory Signature Moments).
3. **Zero Layout Jitter:** Motion must clarify *where things came from and where they went* — never jolt adjacent text, shift sibling columns, or collapse headers mid-gesture.

---

## Audit & Refinement Checklist

### 1. Value-Scoped Animations (`LK-P01`)
- Always bind `.animation(.snappy, value: state)` to the exact equatable state that changed, or wrap mutations in `withAnimation(.snappy) { ... }`. Never use bare implicit `.animation(_:)` without `value:`.
- Never animate unrelated layout changes caused by async data arrival on first appear (guard initial hydration so lists don't fly in from `(0, 0)` on launch).

### 2. Crisp Numeric & Text Transitions (`LK-T02`)
- Apply `.contentTransition(.numericText(countsDown: ...))` + `.monospacedDigit()` on live counters, timers, progress percentages, and financial/metric readouts so digits roll smoothly without shifting horizontal width.
- Pair with `.animation(.snappy(duration: 0.25), value: count)`.

### 3. Symbol & Icon Vitality
- Use native SF Symbol effects sparingly and purposefully:
  - `.symbolEffect(.bounce, value: trigger)` on discreet confirmations (bookmark, favorite, add)
  - `.contentTransition(.symbolEffect(.replace))` when toggling mutually exclusive icons (play ↔ pause, lock ↔ unlock, mute ↔ unmute)
  - Never leave looping `.pulse` or `.variableColor` animations running indefinitely on calm utility screens (violates Restraint).

### 4. Interactive Gestures & Direct Manipulation
- Prefer native SwiftUI interactive primitives first: `.swipeActions`, `.contextMenu`, `.refreshable`, `.draggable` / `.dropDestination` (and `reorderable()` / `swipeActionsContainer()` on iOS 27 — consult `swiftui-whats-new-27` when installed).
- When building a custom gesture inside a `BRAND.md` Signature Moment:
  - Track drag continuously with 1:1 finger follow + gentle rubber-banding past bounds.
  - Project release velocity so quick flicks commit naturally instead of snapping back.
  - Always remain interruptible mid-flight.

### 5. Declarative Haptics (`.sensoryFeedback` — `LK-S09`)
Replace legacy `UIImpactFeedbackGenerator` / `UINotificationFeedbackGenerator` calls with declarative SwiftUI `.sensoryFeedback`:
- `.sensoryFeedback(.selection, trigger: selectedFilter)` — subtle detent on filter/picker changes
- `.sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: toggleState)` — tactile confirmation on primary switches or swipe commits
- `.sensoryFeedback(.success, trigger: completionCount)` — task/session completed
- `.sensoryFeedback(.warning, trigger: errorCount)` — validation error or destructive guard
- **Restraint:** Never trigger haptics on passive appearance, scroll ticks, or background sync updates.

### 6. Modern `@Animatable` (`LK-S10` — iOS 26+ Only)
- On projects targeting **iOS 26+**, replace verbose nested `AnimatablePair` chains on custom shapes/modifiers with SwiftUI's `@Animatable` macro (marking non-animated stored properties with `@AnimatableIgnored`). On iOS 17–18 targets, `AnimatablePair` remains valid.

### 7. `Reduce Motion` Parity (`LK-X03` — Mandatory)
Inspect `@Environment(\.accessibilityReduceMotion) private var reduceMotion`:
- Every spatial slide, zoom, spring bounce, or matched-geometry flyout must have a clean **cross-dissolve or instant fallback** when `reduceMotion` is `true`.
- Essential state changes must remain clearly communicated without motion (color/checkmark/text update + optional gentle haptic).

---

## Live Verification

Test every modified interaction on a live Simulator:
1. Trigger the toggle/counter/gesture repeatedly at rapid speed — confirm it stays interruptible with **zero layout jumps**.
2. Toggle **Reduce Motion** in Simulator Accessibility settings and re-test — confirm every flow transitions smoothly via dissolve/instant state with no stale stuck frames.
