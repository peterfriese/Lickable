# RoastLog — Specialty Coffee Brew Journal & Pour-Over Timer

> **Archetype:** Offline-First Utility / Tracker + Interactive Live Timer + Entry Sheet  
> **Model:** Gemini Neon (High) (`gemini-4-neon-high`) via Antigravity CLI (`agy 1.6.4`)  
> **Verbatim Prompt:** [prompt.md](./prompt.md) · **Full Telemetry:** [run-metadata.json](./run-metadata.json)

---

## Interactive Screencast (Without vs. With Lickable)

![RoastLog side-by-side walkthrough — Without Lickable vs With Lickable](./media/side-by-side.gif)

- **Full-resolution MP4:** [`media/side-by-side.mp4`](./media/side-by-side.mp4) (`966 KB`) · Individual clips: [`without/walkthrough.mp4`](./media/without/walkthrough.mp4) · [`with/walkthrough.mp4`](./media/with/walkthrough.mp4)
- **Interactive Wipe/Flip HTML Gallery:** [`media/compare/review-gallery.html`](./media/compare/review-gallery.html)

---

## Quantitative Results

| Metric | Without Lickable | With Lickable | Delta |
| :--- | :---: | :---: | :---: |
| **Build (`flowdeck build`, iOS 26+)** | PASS *(0 fix passes)* | PASS *(0 fix passes)* | — |
| **Generation Duration** | 324.6s | 397.9s | +73.3s *(includes `init` + `detect`/`contrast` audit loop)* |
| **Swift Files / Lines of Code** | 13 files / 2,593 LOC | **11 files / 2,224 LOC** | **−369 LOC (−14.2%)** |
| **Design Contracts (`PRODUCT.md` / `BRAND.md`)** | None | Both authored (1 Signature Moment) | +Explicit architecture |
| **`lickable detect` Findings** | **23** *(3 Errors · 14 Warnings · 6 Info)* | **0** *(0 suppressions)* | **−23 (−100%)** |
| **`lickable contrast` (WCAG 2.1 AA/AAA)** | 1 token (`AccentColor`), **1 fail** *(min 4.03:1)* | **3 tokens** (`AccentColor`, `BloomTint`, `RoastGold`), **0 fails** *(min 5.52:1)* | **21/21 checks passing** |
| **Cupertino Craft Score (`lickable eval score`)** | 81.34 / 100 | **100.00 / 100** | **+18.66 pts** |
| **Live Simulator AX Undersized Controls (`<44pt`)** | 5 *(31–32pt filter chips)* | **1** *(system 36pt nav toolbar button)* | **−4 custom defects** |
| **Live VoiceOver AX Score** | 44.44 | **80.00** | **+35.56 pts** |

### Top Baseline Findings Eliminated by Lickable
- `LK-S02` **(Error)** — Colliding floating `ToolbarItemGroup(placement: .keyboard)` `"Done"` pill in `LogBrewSheet.swift:329`.
- `LK-S04` **(Error)** — Fixed `.system(size:)` font in `BrewTimerView.swift:168` ignoring Dynamic Type.
- `LK-S11` **(Error)** — Index-keyed `ForEach(enumerated())` in `BrewTimerView.swift:255`.
- `LK-C01` **(Warn)** — `AccentColor` failed WCAG 2.1 AA contrast (`4.03:1` < `4.5:1`).
- `LK-A01` **(Warn)** — Fixed-column `LazyVGrid` in `BrewDetailView.swift:141`.
- `LK-S05` *(7×)*, `LK-S06` *(4×)*, `LK-X07` *(4×)* — Undersized `.caption2` labels, plain buttons without hit shapes, and rigid `.lineLimit(1)` truncating tasting notes.

---

## Visual Side-by-Side Comparisons (`lickable compare`)

### Home — Light & Dark Mode
| Light Mode | Dark Mode |
| :---: | :---: |
| ![RoastLog Home Light](./media/compare/compare-01-01-home-light.png) | ![RoastLog Home Dark](./media/compare/compare-02-02-home-dark.png) |

**What changed visually:**
- **Canonical Header & Search:** Without Lickable forced an inline title + always-visible search bar + top-left heart filter button + clipped horizontal pill row (`Espresso` cut off). With Lickable uses a native large `.navigationTitle("RoastLog")` and a canonical segmented `Picker` displaying all 5 methods (`All | V60 | Chemex | AeroPress | Espresso`) cleanly.
- **VoiceOver Readout:** In the live AX tree, Without Lickable exposed 6 disconnected `StaticText` nodes (`"6"`, `"4.5"`, `"3"`, `"Brews"`, `"Avg Rating"`, `"Favorites"`). With Lickable combined each metric into a single accessible element (`"Total Brews, 6"`, `"Avg Rating, 4.5"`, `"Favorites, 3"`).

### Accessibility Dynamic Type (AX3) — The Dramatic Stress Test
![RoastLog Home AX3](./media/compare/compare-03-03-home-ax3.png)

- **Without Lickable (A):** Layout breaks severely — `"Ethiopia..."`, the `V60` capsule wraps vertically into **`V / 6 / 0`**, `"18g..."`, `"2 / :55"`, and `"Cheme"` clips off the right edge.
- **With Lickable (B):** Summary metrics automatically stack vertically via `ViewThatFits`, and the segmented `Brew Method` picker automatically transitions into a native `Brew Method: All` dropdown menu when `dynamicTypeSize.isAccessibilitySize` is active!

### Brew Detail, Pour-Over Timer & Log New Brew Sheet
| Brew Detail | Pour-Over Timer | Log New Brew Sheet |
| :---: | :---: | :---: |
| ![RoastLog Detail](./media/compare/compare-04-04-detail-light.png) | ![RoastLog Timer](./media/compare/compare-05-05-timer-light.png) | ![RoastLog Sheet](./media/compare/compare-06-06-sheet-light.png) |

- **Brew Detail:** Without Lickable built a custom 2-column grid of rounded KPI tiles and an orange floating `Launch Brew Timer` button colliding with the bottom tab bar. With Lickable uses clean native `LabeledContent` rows inside `List(.insetGrouped)` and a canonical `Favorite Recipe` `Toggle`.
- **Brew Timer (Signature Moment):** Without Lickable clipped `AeroPress` off-screen (`Aerc`) and built gray pill controls. With Lickable delivers a multi-segment color-coded extraction ring (`Bloom` / `First Pour` / `Drawdown`), native segmented recipe picker, and iOS 26 `GlassEffectContainer` circular Reset/Skip buttons flanking the copper `Start Brew` button.

---

## Key Code Differences

### Adaptive Summary & Dynamic Type Filter (`BrewJournalView.swift`)

**Without Lickable** — custom scrolling 32pt chip row + rigid horizontal summary stats:
```swift
// without-lickable/Sources/Views/JournalView.swift
ScrollView(.horizontal, showsIndicators: false) {
    HStack(spacing: 8) {
        ForEach(BrewMethodFilter.allCases) { method in
            Button { selectedMethod = method } label: {
                Label(method.title, systemImage: method.icon)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 12).padding(.vertical, 7)
            } // 31-32pt tall (below 44pt minimum), clips "Espresso" on compact width
        }
    }
}
```

**With Lickable** — `ViewThatFits` summary + accessibility-aware native `Picker` switching from `.segmented` to `.menu`:
```swift
// with-lickable/Sources/Views/BrewJournalView.swift
private var summarySection: some View {
    Section {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: 12) { summaryMetrics }
                .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 12) { summaryMetrics }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
    }
}

@ViewBuilder
private var filterSection: some View {
    if dynamicTypeSize.isAccessibilitySize {
        Section {
            Picker("Brew Method", selection: $selectedMethod) {
                ForEach(BrewMethodFilter.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.menu)
        }
    } else {
        Section {
            Picker("Brew Method", selection: $selectedMethod) {
                ForEach(BrewMethodFilter.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }
}
```

---

## Browse the Full Source Code
- **Without Lickable:** [`without-lickable/`](./without-lickable/) ([`RoastLog.xcodeproj`](./without-lickable/RoastLog.xcodeproj))
- **With Lickable:** [`with-lickable/`](./with-lickable/) ([`PRODUCT.md`](./with-lickable/PRODUCT.md) · [`BRAND.md`](./with-lickable/BRAND.md) · [`RoastLog.xcodeproj`](./with-lickable/RoastLog.xcodeproj))
