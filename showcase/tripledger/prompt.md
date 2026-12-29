# TripLedger — Prompt Specification

## Base Product Prompt (Sent Verbatim to Both Arms)

Build a complete, fully functional, offline-first iOS SwiftUI app called **TripLedger** — a shared group trip expense splitter and settlement calculator.

### Core Features & Screens
1. **Trip Overview & Expenses (Primary Screen):**
   - Active trip header: **"Kyoto Autumn 2026"** (4 travelers: **Maya**, **Jonas**, **Priya**, **Sam**; currency `EUR €`), showing total trip spend, your share (logged in as **Maya**), and a clear visual breakdown of who is owed vs. who owes.
   - Grouped list of trip expenses with merchant/title, category icon (Dining, Transit, Lodging, Activities, Groceries), payer, split summary, date, and formatted euro amount.
   - Search expenses by title or notes, and filter by category or payer (`All`, `Maya`, `Jonas`, `Priya`, `Sam`).
   - Swipe or action to delete an expense with confirmation and an Undo action that restores the deleted expense.
   - Prominent action to add a new expense.

2. **Balances & Settle Up View (Tab or Navigation Destination):**
   - Per-traveler net balance summary showing exactly how much each person paid, their fair share, and their net balance (positive = owed money, negative = owes money), with a clean proportional visual balance bar.
   - Automatically computed **Simplified Settlements** list (minimum transfers needed to settle up, e.g., *"Sam pays Maya €142.50"*).
   - Interactive **"Record Settlement"** button / sheet allowing the user to mark a transfer as settled, updating all balances live with smooth numeric transitions.

3. **Expense Detail View:**
   - Full receipt summary: title, category, total amount, date, payer, notes, and exact itemized per-person split breakdown.
   - Delete expense action with destructive confirmation.

4. **Add Expense Sheet:**
   - Modal form to log a new shared expense: title, amount (€), category picker, paid-by traveler picker, split mode (**Equal Split** vs. **Custom Amounts** with live validation showing remaining unallocated amount), date, and optional note.
   - Save adds the expense, recalculates all balances immediately, and dismisses; Cancel guards unsaved edits if the form is dirty.

### Pre-Populated Realistic Sample Data
Include these 8 realistic Kyoto trip expenses (in EUR) on launch across **Maya**, **Jonas**, **Priya**, and **Sam**:
1. **Ryokan Higashiyama (3 Nights)** — Lodging · Paid by Maya · €840.00 · Split equally (4) · Nov 12
2. **Shinkansen Tokyo → Kyoto** — Transit · Paid by Jonas · €360.00 · Split equally (4) · Nov 12
3. **Pontocho Kaiseki Dinner** — Dining · Paid by Priya · €248.00 · Split equally (4) · Nov 12
4. **Arashiyama Bamboo & River Boat** — Activities · Paid by Sam · €96.00 · Split equally (4) · Nov 13
5. **Nishiki Market Tasting & Matcha** — Dining · Paid by Maya · €74.50 · Split equally (4) · Nov 13
6. **Fushimi Inari & Kiyomizu Passes** — Activities · Paid by Jonas · €64.00 · Split equally (4) · Nov 14
7. **7-Eleven Snacks & ICOCA Top-Ups** — Groceries · Paid by Sam · €52.00 · Split equally (4) · Nov 14
8. **Gion Ramen & Highballs** — Dining · Paid by Priya · €118.50 · Split equally (4) · Nov 15

### Technical Constraints
- Pure SwiftUI targeting iOS 26.0+ (no external third-party packages).
- Keep the existing `project.yml` bundle ID and scheme intact; place all Swift source files under `Sources/` (XcodeGen auto-includes `Sources/`).
- Make sure `xcodegen generate` and `flowdeck build` succeed with zero compiler errors.
- Support both Light Mode and Dark Mode cleanly.

---

## Lickable Addendum (Appended ONLY to the `with-lickable` Arm)

Use the installed `lickable` skill (`skills/lickable/SKILL.md` and `rules/AGENTS.md`) throughout this build:
1. Run `init` / `shape` thinking first: create `PRODUCT.md` (`min_ios_version: "26.0"`, `offline_posture: "offline-first"`) and `BRAND.md` (YAML frontmatter with Cupertino Neighbors like Apple Wallet & Apple Reminders, semantic indigo/slate accent + accessible positive/negative balance tokens in `Assets.xcassets`, crisp tabular typography, and 1–2 documented Signature Moments such as the proportional per-traveler Balance Bar).
2. Implement the entire UI adhering to the Cupertino Craft Floor: canonical `List(.insetGrouped)` / `Form`, semantic system surfaces (zero hardcoded dark hex fintech cards), iOS 26+ Liquid Glass layer discipline, tabular `.contentTransition(.numericText())`, Dynamic Type, WCAG 2.1 AA/AAA Asset Catalog contrast, VoiceOver combined rows & ≥44pt hit targets, `.interactiveDismissDisabled` on dirty sheets, full Undo restoration, and Restraint (zero invented chrome).
3. Run Lickable's static audit CLI on the project (`detect` and `contrast`) and resolve all errors and warnings until `detect` reports 0 errors and `contrast` passes WCAG AA+.
4. Verify the project compiles cleanly with `xcodegen generate` and `flowdeck build`.
