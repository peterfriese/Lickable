# `lickable surfaces` — Widgets, Live Activities, Control Center & App Intents Snippets

Use `lickable surfaces` as an optional pass whenever an app extends beyond its main window onto Apple's **glanceable system surfaces**: Home Screen & Lock Screen Widgets (`WidgetKit`), Live Activities & Dynamic Island (`ActivityKit`), Control Center controls, and Interactive Snippets (`AppIntents`).

> **Authoritative Apple Resource Routing:**
> 1. Read local Xcode `AdditionalDocumentation/WidgetKit-Implementing-Liquid-Glass-Design.md` and `AppIntents-Updates.md`.
> 2. Load installed `app-intents-specialist` / `app-intents-whats-new-27` for App Intents & `SnippetIntent` API specifics.
> 3. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/widgets.md`, `live-activities.md`, `controls.md`, `app-shortcuts.md`.

---

## Core Principle: Glanceable in < 1 Second, Deep-Linked to the App

System surfaces are **not mini apps**. Each surface should answer one immediate question or execute one crisp, atomic action, then hand deeper interaction cleanly to the main app via deep links or `OpenIntent`.

---

## 1. Home Screen & Lock Screen Widgets (`WidgetKit`)
- **Single clear hierarchy per size:**
  - `systemSmall`: 1 primary fact + optional 1 short label (zero multi-button grids).
  - `systemMedium` / `systemLarge`: 2–4 scannable items with generous breathing room and optical concentricity (`ContainerRelativeShape()` / `containerBackground`).
  - Lock Screen (`accessoryCircular`, `accessoryRectangular`, `accessoryInline`): crisp monochrome/vibrant SF Symbols and concise text; never rely on background color fills.
- **Accented / Tinted / Clear (Liquid Glass) Rendering Modes:** Test `.widgetAccentable()` so key glyphs/metrics stand out cleanly in Tinted and Clear Home Screen modes without turning into solid blobs.
- **Interactive Widget Controls:** Keep `Button(intent:)` / `Toggle(intent:)` targets ≥44pt (or clearly separated), with immediate optimistic timeline updates.
- **Calm Empty & Placeholder States:** Provide meaningful `placeholder(in:)` redacted previews and helpful zero-data states (never raw `"--"` errors).

## 2. Live Activities & Dynamic Island (`ActivityKit`)
- **Glanceable Restraint:** Show only the 1–2 essential live facts (e.g., active timer + title, delivery ETA + status); never cram full-screen forms or tiny `.caption2` paragraphs into the Dynamic Island.
- **Monospaced Live Timers (`LK-T02`):** Use `Text(timerInterval:countsDown:)` + `.monospacedDigit()` so Lock Screen and Dynamic Island timers tick smoothly without waking the app every second.
- **Compact Leading / Trailing Budget:** Keep compact Island views narrow enough to never clip on any iPhone Dynamic Island width; test `compact`, `minimal`, `expanded`, and Lock Screen banner presentations.
- **Lifecycle Hygiene:** Always update or end Live Activities cleanly when a session finishes, cancels, or exceeds its stale date (never leave orphaned activities on the Lock Screen).

## 3. Control Center Controls (`ControlWidget`)
- **Atomic, instant toggles/actions:** Clear 1–2 word title, single bare SF Symbol, distinct active/inactive value label (`"On"` / `"Off"`, `"Recording"`), and immediate state reflection.
- **Zero visual clutter:** Follow Apple's exact Control Center shape & tint conventions — no custom backgrounds.

## 4. App Intents & Interactive Snippets (`SnippetIntent`)
- **Compact & Self-Contained:** Siri / Shortcuts / Spotlight snippets should confirm the result cleanly in ≤3 visual rows with at most 1–2 interactive `Button(intent:)` actions.
- **Consistent Voice & Visual Language:** Share the app's `BRAND.md` accent color, typography voice, and SF Symbols so snippets feel unmistakably part of the same product.
- **Defer API correctness** (`perform()` sendability, confirmation dialogs, `LocalizedStringResource`, entity queries) to `app-intents-specialist` / `app-intents-whats-new-27`.
