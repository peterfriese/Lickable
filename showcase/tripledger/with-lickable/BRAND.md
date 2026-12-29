---
schema_version: 1
cupertino_neighbors: ["Wallet", "Reminders"]
accent_color: "AccentColor"
typography_design: "default"
signature_moments:
  - id: "proportional-balance-bar"
    name: "Proportional Diverging Balance Bar"
    owner: "Sources/Views/Components/ProportionalBalanceBar.swift"
    rationale: "Gives instant visual clarity on who is owed vs. who owes across the group using a zero-centered proportional bar with semantic balance tokens and smooth numeric transitions."
  - id: "trip-summary-overview"
    name: "Trip Spend & Standing Overview"
    owner: "Sources/Views/Components/TripSummaryCard.swift"
    rationale: "Anchors the top of the Kyoto trip ledger with Wallet-inspired tabular figures for total spend, personal share, and at-a-glance traveler balance standing on canonical grouped surfaces."
---

# TripLedger — Brand & Native Craft Contract

## Cupertino Neighbor Bar
Apple Wallet meets Apple Reminders: crisp financial clarity with tabular numerals, semantic balance color coding, and dead-quiet canonical iOS 26 chrome everywhere else.

## Authored Identity (Layers Apple Leaves Open)
- **Accent Color:** `AccentColor` (Kyoto Indigo — `#3646B5` Light, `#263394` Light High Contrast, `#8E9EFF` Dark, `#ABB8FF` Dark High Contrast; WCAG AA/AAA verified across Light, Dark, and Elevated Dark surfaces).
- **Semantic Balance Tokens:**
  - `BalancePositive` (Emerald Jade — owed money): `#146C43` Light / `#4CD995` Dark
  - `BalanceNegative` (Kyoto Vermilion — owes money): `#B8292F` Light / `#FF7A7A` Dark
  - `BalanceNeutral` (Cool Slate — settled): `#525965` Light / `#A7B0BE` Dark
- **Typography Voice:** System SF Pro Dynamic Type hierarchy paired with `.monospacedDigit()` and `.contentTransition(.numericText())` on all monetary totals, shares, and settlement amounts.
- **Iconography:** SF Symbols with `.hierarchical` rendering for category icons; bare glyphs (`"plus"`, `"line.3.horizontal.decrease"`, `"arrow.uturn.backward"`, `"trash"`) inside toolbar and Liquid Glass controls.
- **Motion & Haptics:** Crisp `.snappy` springs for filter and balance transitions, declarative `.sensoryFeedback` on expense creation, settlement recording, and undo restoration, with full `Reduce Motion` parity.
- **Copy Voice:** Calm, direct, verb-specific labels (`"Delete Expense"`, `"Record Settlement"`, `"Discard Changes"`), never nagging tips or vague `"OK"` confirmations.

## Signature Moments (Budget: Max 2)
1. **Proportional Diverging Balance Bar (`proportional-balance-bar`):** Owned by `ProportionalBalanceBar.swift`. Renders a zero-centered proportional bar scaled to the group's largest net balance, extending right in `BalancePositive` for creditors and left in `BalanceNegative` for debtors, using a custom SwiftUI `Layout` (zero `GeometryReader`) with full Dynamic Type and VoiceOver accessibility.
2. **Trip Spend & Standing Overview (`trip-summary-overview`):** Owned by `TripSummaryCard.swift`. Presents the active trip title, traveler roster, total EUR spend, Maya's personal share and net standing, and compact group balance overview inside a canonical inset-grouped section.

## Explicit Native Contracts (Do Not Violate)
- All primary screens use `TabView` (iOS 26 floating Liquid Glass tab bar with `.tabViewStyle(.sidebarAdaptable)`), `NavigationStack`, `List(.insetGrouped)`, and `Form` with untouched semantic system surfaces.
- Never apply `.glassEffect` inside scrolling `List` rows or stack legacy blur materials with Liquid Glass.
- Sheets (`AddExpenseSheet`, `RecordSettlementSheet`) wrap `Form` in `NavigationStack`, use canonical top-bar `.cancellationAction` / `.confirmationAction` toolbar items, and enforce `.interactiveDismissDisabled` + discard confirmation when dirty.
- Zero invented chrome: no inline `"Tip: … Got it"` footers, no persistent `Offline` toolbar badges, no floating keyboard `"Done"` toolbars, and no pinned bottom save bars inside sheets.
- Continuous layout adaptivity across iPhone and iPad using `@Environment(\.horizontalSizeClass)`, `AnyLayout`, `ViewThatFits`, and Dynamic Type scaling without `UIScreen.main` or `UIDevice` branching.
