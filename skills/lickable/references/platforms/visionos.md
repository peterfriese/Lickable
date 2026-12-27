# Lickable Platform Overlay — visionOS

Apply this overlay alongside the shared Cupertino Craft Floor whenever `PRODUCT.md`, `.xcodeproj`, or `Package.swift` targets **visionOS** (`visionos` Lick auto-enabled).

> **Authoritative Apple Resource Routing:**
> 1. Read local Xcode `AdditionalDocumentation/Widgets-for-visionOS.md`.
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/designing-for-visionos.md`, `spatial-layout.md`, `ornaments.md`, `eyes.md`, `materials.md`.

---

## Core Principle: Spatial Glass, Effortless Eye Targeting & Comfort

On Apple Vision Pro, windows float in the user's physical room. Glassmorphic translucency, eye-tracking hover feedback, and generous comfortable spacing make interfaces feel physically present and fatigue-free.

---

## visionOS Craft Checklist

### 1. Glassmorphic Window Surfaces (`LK-VIS02`)
- Embrace the default system glass window material (`.glassBackgroundEffect()`) so windows adapt dynamically to lighting in the user's room.
- Never slap an opaque `.background(.white)` or `.background(.black)` across an entire visionOS window (blocking passthrough lighting and contrast adaptation).

### 2. Eye-Tracking Hover Effects & 60pt Comfort Targets (`LK-VIS01`)
- Native `Button`, `NavigationLink`, and `List` rows receive eye-tracking hover highlights automatically.
- Every custom interactive view or `.buttonStyle(.plain)` control **must** attach `.hoverEffect()` (and `.contentShape(.hoverEffect, ...)` matching its visual shape) so the user always sees immediate gaze confirmation before pinching.
- Maintain generous interactive spacing (at least 60pt effective target/center-to-center comfort spacing for frequently tapped controls) to reduce eye strain.

### 3. Ornaments Instead of Crowded In-Window Chrome (`LK-VIS03`)
- Move persistent toolbars, playback controls, and floating tab bars outside the main window surface into spatial **Ornaments** (`.ornament(attachmentAnchor: .scene(.bottom))` or `.tabViewStyle(.sidebarAdaptable)`) rather than pinning heavy `.safeAreaInset(edge: .bottom)` bars inside content.

### 4. Spatial Depth, Legibility & Comfort
- Keep primary text crisp and well-spaced (medium weight reads better than ultra-thin on spatial glass).
- Use subtle Z-depth separation (`.offset(z:)` / `.glassBackgroundEffect`) sparingly to clarify hierarchy — never scatter unrelated floating panels outside the user's natural field of view.
- Pair meaningful spatial interactions with subtle system/spatial audio feedback rather than silent state shifts.
