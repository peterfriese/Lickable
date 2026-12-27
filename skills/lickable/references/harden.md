# `lickable harden` — Resilience, Data Integrity, Keyboard & Accessibility

Use `lickable harden` to catch the real-world edge cases that separate a pretty prototype from a rock-solid Apple app: connectivity-posture resilience, unsaved-form protection, complete Undo restoration, clean keyboard flows, and VoiceOver tree hygiene.

> **Authoritative Apple Resource Routing:**
> 1. Check local Xcode `AdditionalDocumentation/Implementing-Assistive-Access-in-iOS.md`.
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/accessibility.md`, `undo-and-redo.md`, `keyboards.md`, `alerts.md`.

---

## 1. Connectivity Resilience (Governed by `PRODUCT.md`)

Check `PRODUCT.md` `offline_posture` first:
- **`offline-first` apps:** Must stay visually quiet when offline. Never place persistent global `Offline` pills, yellow banners, or warning triangles in navigation bars on screens that work locally (`LK-R02`). Surface connectivity only when the user triggers an explicitly online action (e.g., remote lookup, cloud sign-in, share link) via a concise inline message or `.alert` with retry.
- **`hybrid` / `online-required` apps:** Communicate degraded or lost connectivity calmly and honestly where live data accuracy matters (e.g., banking, chat, live transit, multiplayer) — without jarring modal loops or discarding in-flight user input.
- **No destructive optimistic wipes:** Failed syncs must never silently discard local edits; keep local state authoritative and queue/retry cleanly.

---

## 2. Unsaved-Form Dismiss Guards (`LK-K01`)

Audit every modal creation/editing sheet (`.sheet`, `.fullScreenCover`):
1. Compute `var hasUnsavedChanges: Bool` accurately by comparing draft fields against the initial snapshot (trimmed text, selected pickers, toggles).
2. Attach `.interactiveDismissDisabled(hasUnsavedChanges)` so an accidental swipe-down never silently throws away user input.
3. On Cancel:
   - If `!hasUnsavedChanges`: dismiss immediately with zero friction.
   - If `hasUnsavedChanges`: present `.confirmationDialog("Discard Changes?", ...)` with a destructive `"Discard Changes"` button and `"Keep Editing"` cancel action.
4. On Save/Done (`.confirmationAction` in top navigation bar): disable until required fields are valid, validate inline cleanly, and dismiss only after persistence succeeds.

---

## 3. Undo & Destructive Action Integrity (`LK-K02`)

Audit every delete, archive, clear, or batch mutation:
- **Undo must restore *complete* state:** Restoring an item must bring back its relationships, timestamps, ordering/sort index, history, tags, and attachments — not a half-empty shell.
- **Wire native `UndoManager` where appropriate:** Register undo actions with `@Environment(\.undoManager)` so shake-to-undo, iPad three-finger swipe, and hardware keyboard `⌘Z` work naturally alongside any in-app undo affordance.
- **Irreversible actions require confirmation:** Permanent deletes or account resets must use `.confirmationDialog` or `.alert` with explicit `.destructive` button roles and verb-specific labels (`"Delete Account"`, `"Clear History"` — never vague `"OK"` or `"Yes"`).

---

## 4. Keyboard Ergonomics (`LK-S02`)

- **No colliding floating keyboard `"Done"` pills:** Remove unnecessary `ToolbarItemGroup(placement: .keyboard)` bars on sheets where `.scrollDismissesKeyboard(.interactively)`, `.submitLabel(.next / .done)` + `.onSubmit`, and top-bar `.confirmationAction` already provide clean dismissal.
- **Smooth field-to-field focus:** Chain `@FocusState` enums across multi-field forms so pressing Return advances focus cleanly from field 1 → field 2 → submit.
- **Numeric pads:** If a `.decimalPad` or `.numberPad` field genuinely cannot be committed via the top navigation bar, verify any keyboard accessory does not collide with sheet chrome across targeted widths.
- **Hardware keyboard support (iPad / Duo):** Verify Escape dismisses unmodified sheets (or triggers the discard guard if dirty) and primary actions support standard `.keyboardShortcut` where helpful (`⌘N`, `⌘F`, `⌘Z`).

---

## 5. Accessibility, Dynamic Type & VoiceOver Tree Hygiene (`LK-X01`–`LK-X04`)

Verify live on Simulator (via RocketSim snapshot, FlowDeck UI tree, PhoneRig `get_ui_tree`, or Accessibility Inspector):
- **Dynamic Type AX2 / AX3:** No clipped titles, no overlapping trailing badges, no fixed `.system(size:)` fonts, no unscrollable clipped modals.
- **Hit targets:** Every interactive control is ≥44×44pt (`LK-X02`).
- **VoiceOver labels & values:**
  - Zero raw SF Symbol names read aloud; every icon button uses `Label(...)` or `.accessibilityLabel(...)` (`LK-X01`).
  - Use `.accessibilityValue(...)` for dynamic states (progress, toggle summaries, ratings) rather than cramming everything into one giant label.
  - Mark purely decorative images/dividers with `.accessibilityHidden(true)`.
  - Combine composite rows/cards with `.accessibilityElement(children: .combine)` and expose secondary actions via `.accessibilityAction(named:)`.
- **VoiceOver Focus Management:** When a modal opens/closes or a search clears, focus lands logically — never stranded on a vanished node.
