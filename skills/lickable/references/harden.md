# `lickable harden` — Resilience, Data Integrity, Keyboard, AX & Live Activities

Use `lickable harden` to catch the real-world edge cases that separate a pretty prototype from a rock-solid Apple app: offline-first quietness, unsaved-form protection, complete Undo restoration, clean keyboard flows, VoiceOver tree hygiene, and Live Activities / Dynamic Island craft.

---

## 1. Offline-First Resilience (Quiet by Default)

Check `PRODUCT.md` for the app's connectivity posture:
- **Offline-first apps must stay visually quiet when offline.** Never place persistent `Offline` pills, yellow banners, or warning triangles in navigation bars on screens that work locally.
- **Surface connectivity only at the moment of need:** When the user triggers an explicitly online action (e.g., cover lookup, cloud sign-in, share link) while offline, show a concise, actionable inline error or `.alert` with a retry path — never a silent spin or a permanent global banner.
- **No destructive optimistic wipes:** Failed syncs must never silently discard local edits; keep local state authoritative and queue/retry cleanly.

---

## 2. Unsaved-Form Dismiss Guards

Audit every modal creation/editing sheet (`.sheet`, `.fullScreenCover`):
1. Compute `var hasUnsavedChanges: Bool` accurately by comparing draft fields against the initial snapshot (trimmed text, selected pickers, toggles).
2. Attach `.interactiveDismissDisabled(hasUnsavedChanges)` so an accidental swipe-down never silently throws away user input.
3. On Cancel:
   - If `!hasUnsavedChanges`: dismiss immediately with zero friction.
   - If `hasUnsavedChanges`: present `.confirmationDialog("Discard Changes?", ...)` with a destructive `"Discard Changes"` button and `"Keep Editing"` cancel action.
4. On Save/Done (`.confirmationAction` in top navigation bar): disable until required fields are valid, validate inline cleanly, and dismiss only after persistence succeeds.

---

## 3. Undo & Destructive Action Integrity

Audit every delete, archive, clear, or batch mutation:
- **Undo must restore *complete* state:** Restoring an item must bring back its relationships, timestamps, ordering/sort index, progress history, tags, and attachments — not a half-empty shell.
- **Wire native `UndoManager` where appropriate:** Register undo actions with `@Environment(\.undoManager)` so shake-to-undo, iPad three-finger swipe, and hardware keyboard `⌘Z` work naturally alongside any in-app undo affordance.
- **Irreversible actions require confirmation:** Permanent deletes or account resets must use `.confirmationDialog` or `.alert` with explicit `.destructive` button roles and clear consequences in the message.

---

## 4. Keyboard Ergonomics (iOS 26/27 & Hardware Keyboards)

- **No colliding floating keyboard `"Done"` pills:** Remove unnecessary `ToolbarItemGroup(placement: .keyboard)` bars on sheets where `.scrollDismissesKeyboard(.interactively)`, `.submitLabel(.next / .done)` + `.onSubmit`, and top-bar `.confirmationAction` already provide clean dismissal.
- **Smooth field-to-field focus:** Chain `@FocusState` enums across multi-field forms so pressing Return advances focus cleanly from field 1 → field 2 → submit.
- **Numeric pads:** If a `.decimalPad` or `.numberPad` field genuinely cannot be committed via the top navigation bar, verify the keyboard accessory does not collide with iOS 26/27 sheet chrome on both compact iPhone and unfolded iPhone Duo.
- **Hardware keyboard support (iPad / Duo):** Verify Escape dismisses unmodified sheets (or triggers the discard guard if dirty) and primary actions support standard `.keyboardShortcut` where helpful (`⌘N`, `⌘F`, `⌘Z`).

---

## 5. Accessibility, Dynamic Type & VoiceOver Tree Hygiene

Verify live on Simulator (via RocketSim snapshot, FlowDeck UI tree, PhoneRig `get_ui_tree`, or Accessibility Inspector):
- **Dynamic Type AX2 / AX3:** No clipped titles, no overlapping trailing badges, no fixed `.system(size:)` fonts, no unscrollable clipped modals.
- **Hit targets:** Every interactive control is ≥44×44pt.
- **VoiceOver labels & values:**
  - Zero raw SF Symbol names read aloud; every icon button uses `Label(...)` or `.accessibilityLabel(...)`.
  - Use `.accessibilityValue(...)` for dynamic states (progress, toggle summaries, ratings) rather than cramming everything into one giant label.
  - Mark purely decorative images/dividers with `.accessibilityHidden(true)`.
  - Combine composite rows/cards with `.accessibilityElement(children: .combine)` and expose secondary actions via `.accessibilityAction(named:)`.
- **VoiceOver Focus Management:** When a modal opens/closes or a search clears, focus lands logically — never stranded on a vanished node.

---

## 6. Live Activities & Dynamic Island (If Present)

If the app ships `ActivityKit` Live Activities:
- **Glanceable Restraint:** Show only the 1–2 essential live facts (e.g., active timer + title); never cram full-screen controls or tiny `.caption2` paragraphs into the Dynamic Island.
- **Monospaced Live Timers:** Use `Text(timerInterval:countsDown:)` / `.monospacedDigit()` so Lock Screen and Dynamic Island timers stay crisp without waking the app every second.
- **Lifecycle Hygiene:** Always end or update Live Activities cleanly when a session completes, cancels, or the app terminates unexpectedly (avoid orphaned stale activities on the Lock Screen).
- **Compact Leading / Trailing Budget:** Keep compact Island views narrow enough to never clip on any iPhone Dynamic Island width; test both minimal and expanded presentations.
