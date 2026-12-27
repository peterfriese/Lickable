# Lickable Platform Overlay — watchOS

Apply this overlay alongside the shared Cupertino Craft Floor whenever `PRODUCT.md`, `.xcodeproj`, or `Package.swift` targets **watchOS** (`watchos` Lick auto-enabled).

> **Authoritative Apple Resource Routing:**
> 1. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/designing-for-watchos.md`, `digital-crown.md`, `always-on.md`, `widgets.md`.

---

## Core Principle: 2-Second Wrist Glance, Zero Clutter

An Apple Watch interaction lasts **2–5 seconds**. Every screen must communicate one primary metric or action immediately at arm's length and blend seamlessly into the watch bezel.

---

## watchOS Craft Checklist

### 1. OLED Black-Ground & Bezel Discipline (`LK-WCH01`)
- Keep the root canvas pure black (or a subtle full-bleed tinted gradient via `.containerBackground(..., for: .navigation)`) so content dissolves naturally into the curved OLED bezel.
- Never paint full-screen opaque white or light gray backgrounds on watchOS.

### 2. Digital Crown Ergonomics
- Support smooth Digital Crown scrolling natively via `List`, `ScrollView`, and `TabView(.verticalPage)`.
- For custom scrubbers, pickers, or workout steppers, bind `.digitalCrownRotation(...)` with crisp detents and haptic feedback.

### 3. Wrist-Raise Typography & Target Budget (`LK-WCH02`, `LK-WCH03`)
- Keep rows single-column (`List` or `VStack` — never pack 4+ items side-by-side in an `HStack`).
- Avoid `.caption2` or sub-13pt fixed fonts; prefer `.headline`, `.body`, `.title2` + `.monospacedDigit()` for live metrics and timers.
- Make buttons full-width pills or generously spaced circular toolbar actions (`.toolbar { ToolbarItem(placement: .bottomBar) { ... } }`).

### 4. Always-On Display & Smart Stack Widgets
- Read `@Environment(\.isLuminanceReduced)` to dim secondary animations, pause sub-second timers, and hide sensitive data cleanly when the wrist drops.
- Ship concise Smart Stack `WidgetKit` views (`.accessoryRectangular` / `.accessoryCircular`) with relevance timelines so the right card surfaces automatically when needed.
