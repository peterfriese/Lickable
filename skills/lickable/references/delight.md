# `lickable delight` — Signature-Moment-Budgeted Craft Elevation

Use `lickable delight` to elevate an app from "cleanly native" to **genuinely unforgettable** — strictly budgeted to the **1–2 Signature Moments documented in `BRAND.md`** (plus the App Icon).

> **Restraint Guardrail (Non-Negotiable):** Never spread shaders, `MeshGradient`, or bouncy animations across ordinary lists, settings screens, or toolbars. Surroundings stay dead-quiet on the Cupertino Craft Floor so the 1–2 Signature Moments feel earned and unmistakably Apple.
>
> **Authoritative Apple Resource Routing:**
> 1. Check local Xcode `AdditionalDocumentation` (`SwiftUI-Implementing-Liquid-Glass-Design.md`) and `swiftui-specialist`.
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/app-icons.md`, `motion.md`, `materials.md`.

---

## Pre-Flight: Verify the Signature Budget

1. Read `BRAND.md` (`scripts/lickable context`). Identify the exact 1–2 `signature_moments`, their owning Swift files, and any active **Soul** (load `scripts/lickable soul show <id>` for authentic Signature Moment archetypes and anti-caricature guardrails).
2. If the user asks to elevate a screen that is *not* a documented Signature Moment, either confirm they want to designate it as one (staying within the max-2 budget) or route them to `lickable polish` / `lickable feel`.

---

## High-Craft Apple Techniques for Signature Moments

### 1. Atmospheric Depth (`MeshGradient` & Artwork Sampling)
- Use iOS 18+ `MeshGradient` (slowly breathing or seeded from dominant artwork colors, paused cleanly when `accessibilityReduceMotion` is `true`) for hero media backdrops, Now Playing canvases, or celebratory completion cards.
- Always layer a subtle legibility scrim behind foreground text so WCAG AA ≥4.5:1 holds across bright and dark imagery.

### 2. Scroll-Driven Choreography (`.scrollTransition` & `.visualEffect`)
- Use `.scrollTransition(.interactive, axis: .horizontal)` for subtle optical scale/opacity/parallax on featured carousels and editorial hero headers — zero `GeometryReader` layout thrashing (`LK-S15`).
- Keep scale deltas refined (e.g., `0.94...1.0`) and disable spatial shifts when `accessibilityReduceMotion` is enabled (`LK-X03`).

### 3. Fluid Shared-Element Transitions (`.navigationTransition(.zoom)` + `.matchedTransitionSource`)
- On iOS 18+, elevate hero card → detail navigation using `.matchedTransitionSource(id:in:)` + `.navigationTransition(.zoom(sourceID:in:))` so media and cards expand seamlessly from their exact screen origin and support interactive pull-to-dismiss.

### 4. Subtle Metal Shaders (`.colorEffect` / `.layerEffect` / `.distortionEffect`)
- Reserve lightweight SwiftUI Metal shaders for signature tactile surfaces (e.g., shimmer on an unlocked achievement badge, subtle ripple on commit, live audio visualizer).
- Keep shader math 120fps-friendly (pure per-pixel math, zero offscreen allocations per frame) and fall back cleanly under `accessibilityReduceMotion` / Low Power Mode.

### 5. Tactile Symbol & Numeric Flourishes
- Pair `.contentTransition(.numericText())` + `.monospacedDigit()` + `.sensoryFeedback(.success, trigger:)` + restrained `.symbolEffect(.bounce, value:)` on the single core user triumph moment (completing a goal, finishing a workout, shipping a streak).

### 6. App Icon & Layered Glass Icon Craft
- Treat the App Icon as the app's #1 Signature Moment: bold silhouette, clean concentric optical margin, balanced specular depth across Default, Dark, Tinted, and (iOS 26+) Clear / Liquid Glass icon modes.

---

## Mandatory Parity Check

Every Signature Moment must still pass:
- **Light, Dark, Elevated Dark** contrast ≥4.5:1
- **Dynamic Type AX2/AX3** (zero clipped hero text)
- **`Reduce Motion` & `Reduce Transparency`** (calm, legible static/cross-dissolve fallback)
- **VoiceOver** (concise label, zero decorative noise)
