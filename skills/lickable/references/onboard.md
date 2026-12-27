# `lickable onboard` — Value-First Entry, Permission Priming & Native TipKit

Use `lickable onboard` to craft a first-run experience that earns trust immediately — dropping users straight into real value, asking for permissions only at the moment of need, and replacing nagging inline banners with native `TipKit` when guidance is genuinely warranted.

> **Authoritative Apple Resource Routing:**
> 1. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/onboarding.md`, `privacy.md`, `accessing-private-data.md`.
> 2. Consult `developer.apple.com/documentation/tipkit.md` for native `Tip` / `.popoverTip` / `TipView` APIs.

---

## Core Principle: Show the App First, Not a Carousel of Promises

Apple's flagship apps (Notes, Reminders, Freeform, Weather, Journal) drop you straight into a working, inviting canvas — not a 5-page marketing slideshow or a mandatory login wall before you've seen the product.

---

## The 5 First-Run Craft Checks

### 1. Value-First Entry (Eliminate Friction Walls)
- Launch directly into the main workspace whenever possible.
- If a brief "What's New" or welcome sheet is genuinely necessary (max 1 screen, Apple-style 3 icon-title-subtitle rows + single `"Continue"` `.borderedProminent` button), present it **once**, never re-trigger it after dismissal, and allow clean skip/dismiss.
- Delay account creation until a user action actually requires sync or cloud identity (and offer `SignInWithAppleButton` alongside other providers).

### 2. Warm, Actionable Empty States
- First-run screens with zero user data must feel intentional, never broken or blank:
  - Use `ContentUnavailableView` with a clear SF Symbol, concise 1-sentence explanation, and a single primary action (`Button("Create First Project") { ... }.buttonStyle(.borderedProminent)`).
  - Alternatively, seed 1–2 lightweight, clearly deletable sample items so the user can feel direct manipulation immediately.

### 3. Just-In-Time Permission Priming
- **Never** fire system alerts for Notifications, Camera, Photos, Location, Microphone, or HealthKit inside `.onAppear` on first launch.
- Ask only right after the user taps the feature that needs that permission (e.g., tapping *"Scan Receipt"* triggers Camera; tapping *"Remind Me"* triggers Notifications).
- Ensure `Info.plist` usage description strings explain the concrete user benefit in plain language.
- Handle `.denied` / `.restricted` gracefully with a calm inline recovery prompt linking to `UIApplication.openSettingsURLString` — never trapping the user in a modal loop.

### 4. Native `TipKit` Over Invented Inline Tips (`LK-R01`)
- Delete hand-rolled `"Tip: Swipe left to … [Got it]"` footers inside lists.
- First ask: *Can the UI be made obvious enough that no tip is needed at all?*
- Only for genuinely non-obvious power features (e.g., a new gesture, filter shortcut, or hardware-keyboard flow), adopt Apple's native **TipKit** (`Tip` protocol + `.popoverTip(...)` with rules/events so tips appear once at the right contextual moment and sync dismissal across devices).

### 5. First-Run Simulator Verification
- Test from a **freshly erased or reinstalled Simulator** (`flowdeck simulator erase` or fresh app container) across Light Mode, Dark Mode, and AX2 Dynamic Type to verify the real Day-0 experience from launch to first completed task.
