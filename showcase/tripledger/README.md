# TripLedger — Group Trip Expense Splitter

> **Archetype:** Data / Finance Utility + Proportional Balance Bars + Settle-Up Flow + Destructive Undo  
> **Model:** Gemini Neon (High) (`gemini-4-neon-high`) via Antigravity CLI (`agy 1.6.4`)  
> **Verbatim Prompt:** [prompt.md](./prompt.md) · **Full Telemetry:** [run-metadata.json](./run-metadata.json)

---

## Interactive Screencast (Without vs. With Lickable)

![TripLedger side-by-side walkthrough — Without Lickable vs With Lickable](./media/side-by-side.gif)

- **Full-resolution MP4:** [`media/side-by-side.mp4`](./media/side-by-side.mp4) (`558 KB`) · Individual clips: [`without/walkthrough.mp4`](./media/without/walkthrough.mp4) · [`with/walkthrough.mp4`](./media/with/walkthrough.mp4)
- **Interactive Wipe/Flip HTML Gallery:** [`media/compare/review-gallery.html`](./media/compare/review-gallery.html)

---

## Quantitative Results

| Metric | Without Lickable | With Lickable | Delta |
| :--- | :---: | :---: | :---: |
| **Build (`flowdeck build`, iOS 26+)** | PASS *(0 fix passes)* | PASS *(0 fix passes)* | — |
| **Generation Duration** | 448.7s | **388.7s** | **−60.0s faster!** |
| **Swift Files / Lines of Code** | 12 files / 2,714 LOC | **21 files / 2,269 LOC** | **−445 LOC (−16.4%)**, cleaner modular split |
| **Design Contracts (`PRODUCT.md` / `BRAND.md`)** | None | Both authored (2 Signature Moments) | +Explicit architecture |
| **`lickable detect` Findings** | **27** *(6 Errors · 13 Warnings · 8 Info)* | **0** *(0 suppressions)* | **−27 (−100%)** |
| **`lickable contrast` (WCAG 2.1 AA/AAA)** | 1 token (`AccentColor`), **1 fail** *(min 3.98:1)* | **4 tokens** (`AccentColor`, `BalancePositive`, `BalanceNegative`, `BalanceNeutral`), **0 fails** *(min 5.52:1)* | **28/28 checks passing** |
| **Cupertino Craft Score (`lickable eval score`)** | 74.66 / 100 | **100.00 / 100** | **+25.34 pts** |
| **Live Simulator AX Undersized Controls (`<44pt`)** | **12** *(14pt `Settle Up` + 11 tiny 28–31pt chips)* | **0** | **−12 (−100%)** |
| **Live VoiceOver AX Score** | 25.00 | **100.00** | **+75.00 pts** |

### Top Baseline Findings Eliminated by Lickable
- `LK-S04` *(6× Errors)* — Fixed `.system(size:)` fonts in `TripTheme.swift`, `AddExpenseSheet.swift`, `ExpenseDetailView.swift`, and `ExpensesOverviewView.swift`.
- `LK-X03` **(Warn)** — Spatial transition in `ContentView.swift:52` without `@Environment(\.accessibilityReduceMotion)` parity.
- `LK-S15` *(2× Warnings)* — `GeometryReader` used to draw balance bars (replaced with a pure SwiftUI `Layout` in `ProportionalBalanceBar.swift`).
- `LK-C01` **(Warn)** — `AccentColor` failed WCAG AA (`3.98:1`).
- `LK-X06` *(3×)*, `LK-S05` *(4×)*, `LK-S06` *(3×)*, `LK-X07` *(4×)* — Uncombined multi-element rows, `.caption2` text, plain buttons without hit shapes, and `.lineLimit(1)` truncation.

---

## Visual Side-by-Side Comparisons (`lickable compare`)

### Home — Light & Dark Mode
| Light Mode | Dark Mode |
| :---: | :---: |
| ![TripLedger Home Light](./media/compare/compare-01-01-home-light.png) | ![TripLedger Home Dark](./media/compare/compare-02-02-home-dark.png) |

**What changed visually:**
- **Restraint Over Redundant Chrome:** Without Lickable placed a giant full-width blue `+ Add Expense` button right inside the top summary card *even though a giant blue `+` button already sat in the top-right toolbar*, stacked **two** scrolling horizontal filter pill bars (`All Payers` + `All Categories`) with 28pt-tall chips, and rendered a tiny `66×14pt` `Settle Up >` link. With Lickable strips away every ounce of duplication: one native segmented payer filter (`All | Maya | Jonas | Priya | Sam`), a quiet category filter menu paired with `+` in a single iOS 26 Liquid Glass toolbar capsule, and a full `52pt`-tall native `"View Balances & Settle Up >"` disclosure row.
- **Locale-Aware Currency & Clean Math:** With Lickable uses `FormatStyle.Currency` (`1.853,00 €`) and exact un-mutated Kyoto balances (`Maya +451,25 €`, `Jonas −39,25 €`, `Priya −96,75 €`, `Sam −315,25 €`), whereas Without Lickable injected an unrequested pre-existing €315.25 settlement from Sam to Maya and used hardcoded `"€1,853.00"` formatting.

### Accessibility Dynamic Type (AX3) — Night and Day
![TripLedger Home AX3](./media/compare/compare-03-03-home-ax3.png)

- **Without Lickable (A):** Complete readability failure — `€1,853.00` stays frozen at a tiny fixed font size while `€463.2 / 5` breaks mid-number onto two lines, traveler names truncate to `"Ma..."` and `"Jon..."`, and `"+ / €13 / 6.00"` wraps vertically across three lines.
- **With Lickable (B):** Textbook Apple Wallet / Reminders adaptivity — `AnyLayout` switches both the spend KPIs and every traveler standing row from `HStackLayout` to `VStackLayout` on `dynamicTypeSize.isAccessibilitySize`, giving every currency figure and diverging balance bar full horizontal width with **zero truncation**.

### Balances & Settle Up + Add Expense Sheet
| Balances & Settle Up | Add Expense Sheet |
| :---: | :---: |
| ![TripLedger Balances](./media/compare/compare-04-04-balances-light.png) | ![TripLedger Add Expense](./media/compare/compare-05-05-sheet-light.png) |

- **Balances & Settle Up:** Without Lickable added an inline explanatory footer (`"Positive amounts (green) are owed to that traveler. Negative amounts..."`) and a heavy solid-navy circular toolbar icon. With Lickable uses a quiet Liquid Glass toolbar icon, crisp zero-centered diverging bars, and clean native `Settle` capsule buttons.
- **Add Expense Sheet:** Both arms build clean native sheets; With Lickable packs `Title`, `Amount`, `Category`, `Paid By`, `Date`, `Equal/Custom Split`, per-traveler live allocations, and `Notes` cleanly with `.interactiveDismissDisabled` and a `"Discard Changes"` confirmation dialog when dirty.

---

## Key Code Differences

### Dynamic Type Reflow & Semantic Balance Tokens (`TripSummaryCard.swift`)

**Without Lickable** — fixed `.system(size: 28)` font, static `HStack`, and redundant in-card `Add Expense` button:
```swift
// without-lickable/Sources/Views/ExpensesOverviewView.swift
HStack(alignment: .firstTextBaseline, spacing: 16) {
    VStack(alignment: .leading, spacing: 3) {
        Text("Total Trip Spend").font(.caption.weight(.medium))
        Text(CurrencyFormatter.formatEUR(cents: totalSpendCents))
            .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit()) // Frozen at AX3!
    }
    Spacer(minLength: 8)
    VStack(alignment: .trailing, spacing: 3) {
        Text("Your Share (\(currentUserBalance.traveler.name))").font(.caption.weight(.medium))
        Text(CurrencyFormatter.formatEUR(cents: currentUserBalance.fairShareCents))
            .font(.title3.weight(.semibold).monospacedDigit()) // Wraps mid-number at AX3!
    }
}
```

**With Lickable** — `AnyLayout` switching smoothly at AX Dynamic Type, semantic `.font(.title.bold())`, WCAG AA/AAA Asset Catalog tokens, and combined VoiceOver elements:
```swift
// with-lickable/Sources/Views/Components/TripSummaryCard.swift
let metricsLayout = dynamicTypeSize.isAccessibilitySize
    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
    : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))

metricsLayout {
    VStack(alignment: .leading, spacing: 2) {
        Text("Total Trip Spend")
            .font(.footnote)
            .foregroundStyle(.secondary)
        Text(CurrencyFormatting.formatEUR(cents: totalSpendCents))
            .font(.title.bold())
            .monospacedDigit()
            .foregroundStyle(.primary)
            .contentTransition(.numericText())
    }
    .accessibilityElement(children: .combine)

    if !dynamicTypeSize.isAccessibilitySize {
        Spacer(minLength: 8)
    }

    VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
        Text("Your Share (\(currentUserBalance.traveler.name))")
            .font(.footnote)
            .foregroundStyle(.secondary)
        Text(CurrencyFormatting.formatEUR(cents: currentUserBalance.fairShareCents))
            .font(.title3.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(.primary)
            .contentTransition(.numericText())
    }
    .accessibilityElement(children: .combine)
}
```

---

## Browse the Full Source Code
- **Without Lickable:** [`without-lickable/`](./without-lickable/) ([`TripLedger.xcodeproj`](./without-lickable/TripLedger.xcodeproj))
- **With Lickable:** [`with-lickable/`](./with-lickable/) ([`PRODUCT.md`](./with-lickable/PRODUCT.md) · [`BRAND.md`](./with-lickable/BRAND.md) · [`TripLedger.xcodeproj`](./with-lickable/TripLedger.xcodeproj))
