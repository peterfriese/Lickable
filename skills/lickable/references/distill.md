# `lickable distill` — Cupertino Subtraction & Decluttering Pass

Use `lickable distill` when a screen feels busy, heavy, noisy, or overly decorated. The goal is **pure subtraction and consolidation** — making the user's content breathe without removing real capabilities.

> **Litmus Test:** *"What can I delete, merge, or quiet on this screen so it feels as calm and confident as Apple Notes, Books, or Reminders?"*
>
> **Authoritative Apple Resource Routing:**
> 1. Check `SwiftUI-New-Toolbar-Features.md` in local Xcode `AdditionalDocumentation`.
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/layout.md`, `toolbars.md`, `lists-and-tables.md`.

---

## The 7 Subtraction Moves

### 1. Delete Invented Chrome (`LK-R01`, `LK-R02`)
- Remove inline `"Tip: … Got it"` list footers, helper banners, and educational callout cards.
- Remove persistent global `Offline` toolbar pills/banners on `offline-first` apps.
- Remove redundant keyboard `"Done"` toolbars (`ToolbarItemGroup(placement: .keyboard)`) when `.scrollDismissesKeyboard(.interactively)` and `.submitLabel` suffice (`LK-S02`).

### 2. Collapse Overloaded Toolbars
- Count items in every `.toolbar`. If a navigation bar has >2 trailing icons, group secondary actions (Sort, Filter, Export, Select, Settings) into a single `Menu` using a bare `"ellipsis"` symbol.
- Keep at most **one** prominent/tinted primary CTA per viewport (`LK-G04`).

### 3. Simplify Crowded Rows & Cards
- Audit every row's metadata items: most list rows need at most **3 signals** (Title, 1 concise subtitle/detail line, and 1 status/trailing value).
- Delete duplicate labels that repeat the section header (e.g., repeating `"Pending"` on every row inside a `"Pending"` section).
- Delete manual `Divider()` calls inside `List` (`LK-S18`) and redundant stroked borders around grouped rows (`List(.insetGrouped)` already separates sections).

### 4. Quiet Competing Visual Emphasis
- Replace multiple colored badges per row with calm `.secondary` typography and reserve color strictly for meaningful status or the single primary tint.
- Replace custom card shadows, nested gradients, and tinted row backgrounds with native semantic surfaces (`Color(.secondarySystemGroupedBackground)`).

### 5. Replace Custom Chrome with Native Controls
- Collapse multi-button filter bars into `Picker(...).pickerStyle(.segmented)` or a toolbar `Menu`.
- Collapse pinned bottom sheet save bars (`.safeAreaInset(edge: .bottom)`) into canonical top-bar `.confirmationAction` (`LK-S08`).

### 6. Preserve Documented Signature Moments
- Check `BRAND.md` before deleting anything expressive. Protect the 1–2 documented Signature Moments and honor the active **Soul**'s `distill` guidance (`references/soul.md`) — distill the *surrounding chrome* so those moments stand out even more.

### 7. Verify Visually Before & After
- Capture a **Before** and **After** Simulator screenshot (Light + Dark) and summarize exactly what was removed and why every user capability remains cleanly reachable.
