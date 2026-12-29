# Spindle — Vinyl Record Library & Listening Queue

> **Archetype:** Editorial Media Collection + Adaptive Artwork Grid + iOS 26 Liquid Glass Floating Accessory  
> **Model:** Gemini Neon (High) (`gemini-4-neon-high`) via Antigravity CLI (`agy 1.6.4`)  
> **Verbatim Prompt:** [prompt.md](./prompt.md) · **Full Telemetry:** [run-metadata.json](./run-metadata.json)

---

## Interactive Screencast (Without vs. With Lickable)

![Spindle side-by-side walkthrough — Without Lickable vs With Lickable](./media/side-by-side.gif)

- **Full-resolution MP4:** [`media/side-by-side.mp4`](./media/side-by-side.mp4) (`1.2 MB`) · Individual clips: [`without/walkthrough.mp4`](./media/without/walkthrough.mp4) · [`with/walkthrough.mp4`](./media/with/walkthrough.mp4)
- **Interactive Wipe/Flip HTML Gallery:** [`media/compare/review-gallery.html`](./media/compare/review-gallery.html)

---

## Quantitative Results

| Metric | Without Lickable | With Lickable | Delta |
| :--- | :---: | :---: | :---: |
| **Build (`flowdeck build`, iOS 26+)** | PASS *(0 fix passes)* | PASS *(0 fix passes)* | — |
| **Generation Duration** | 375.8s | 384.6s | +8.8s *(nearly identical wall time!)* |
| **Swift Files / Lines of Code** | 11 files / 2,977 LOC | **11 files / 2,227 LOC** | **−750 LOC (−25.2%)** |
| **Design Contracts (`PRODUCT.md` / `BRAND.md`)** | None | Both authored (2 Signature Moments) | +Explicit architecture |
| **`lickable detect` Findings** | **66** *(11 Errors · 37 Warnings · 18 Info)* | **0** *(0 suppressions)* | **−66 (−100%)** |
| **`lickable contrast` (WCAG 2.1 AA/AAA)** | `AccentColor` **2 fails** *(min 3.79:1)* | `AccentColor` **0 fails** *(min 5.91:1)* | **7/7 checks passing** |
| **Cupertino Craft Score (`lickable eval score`)** | 49.00 / 100 | **100.00 / 100** | **+51.00 pts** |
| **Live Simulator AX Undersized Controls (`<44pt`)** | 7 *(38pt Play, 36pt Next, 5 chips)* | **5** *(Play & Next fixed to 52×52pt; 5 crate pills remain 32pt)* | **Transport controls fixed** |
| **Live VoiceOver AX Score** | 56.25 | **68.75** | **+12.50 pts** |

### Top Baseline Findings Eliminated by Lickable
- `LK-S04` *(9× Errors)* — Hardcoded `.system(size:)` font sizes throughout `AlbumArtworkView.swift` and cards, causing text to ignore Dynamic Type completely.
- `LK-S11` **(Error)** — Index-keyed `ForEach(enumerated())` in `AddRecordSheet.swift:134`.
- `LK-S12` *(6× Warnings)* — Hardcoded hex/RGB colors inside SwiftUI view modifiers (`AddRecordSheet.swift`).
- `LK-C01` *(2× Warnings)* — `AccentColor` (`#C85A32`) failed WCAG AA on Light grounds (`3.79:1` / `4.23:1`).
- `LK-S05` *(16×)*, `LK-X07` *(15×)*, `LK-S06` *(9×)* — Pervasive `.caption2` text, rigid `.lineLimit(1)`, and plain buttons missing hit shapes.

---

## Visual Side-by-Side Comparisons (`lickable compare`)

### Library — Light & Dark Mode
| Light Mode | Dark Mode |
| :---: | :---: |
| ![Spindle Home Light](./media/compare/compare-01-01-home-light.png) | ![Spindle Home Dark](./media/compare/compare-02-02-home-dark.png) |

**What changed visually:**
- **Sleeve Deference:** Without Lickable stamped a dark `"LOADED"` pill right on top of `"MILES DAVIS"` and a circular heart icon over every sleeve's top-right corner, plus noisy count badges (`All 8`, `Late Night Jazz 3`) and `"8 records in crate · 96 spins"`. With Lickable leaves the modernist procedural vinyl sleeves completely clean, moves the favorite heart and live `"Spinning"` waveform indicator into the calm metadata row below, and pairs editorial `.serif` album titles with SF Pro metadata.
- **iOS 26 Liquid Glass Now Spinning Bar:** Without Lickable drew a single rectangular translucent box with `38×38pt` Play and `36×36pt` Next buttons crowded onto the right edge. With Lickable uses Apple's canonical `GlassEffectContainer` separating a capsule track pill from two distinct `52×52pt` circular Liquid Glass transport buttons.
- **VoiceOver Card Purity:** Without Lickable announced decorative sleeve text twice per card (`"MILES DAVIS, CL 1355, Kind of Blue, COLUMBIA, 1959, Kind of Blue, Miles Davis..."`). With Lickable hides decorative artwork from VoiceOver and announces cleanly: `"Kind of Blue, Miles Davis, 1959, Late Night Jazz, Favorite"`.

### Accessibility Dynamic Type (AX3) — And an Honest Catch
![Spindle Home AX3](./media/compare/compare-03-03-home-ax3.png)

- **Without Lickable (A):** Because the baseline used fixed `.system(size:)` typography across the grid and cards, almost **none** of the screen scaled when AX3 Dynamic Type was enabled — silently ignoring the user's accessibility preference.
- **With Lickable (B):** Typography scales genuinely for AX3 — and live Simulator inspection also surfaced a real next-pass polish opportunity that static AST checks alone can't see: at AX3, the 2-column grid should drop to 1 column (`GridItem(.adaptive(minimum: ...))` scaled with `@ScaledMetric`), the crate filter pills should hit ≥44pt height, and the floating Now Spinning pill should stack its controls vertically. This is exactly why Lickable pairs static `detect` with live Simulator verification (`audit` / `compare`).

### Album Detail, Now Spinning Queue & Add Record Sheet
| Album Detail | Now Spinning & Queue | Add Record Sheet |
| :---: | :---: | :---: |
| ![Spindle Detail](./media/compare/compare-04-04-detail-light.png) | ![Spindle Queue](./media/compare/compare-05-05-queue-light.png) | ![Spindle Sheet](./media/compare/compare-06-06-sheet-light.png) |

- **Now Spinning Queue:** Without Lickable added an inline instructional footer (`"Tap a queued LP to spin it immediately, swipe to..."`) and custom `"Reorder"` button; With Lickable uses Apple Music restraint (`Edit` / `Done`, serif album rows, zero nagging tips).
- **Add Record Sheet:** Without Lickable consumed over a third of the sheet height with a giant sleeve preview and 8 small color-dot buttons (`ForEach(enumerated())`). With Lickable uses a compact inline sleeve preview beside a native `Stepper` palette control so both `Album Details` and `Crate & Pressing` remain immediately visible without scrolling.

---

## Key Code Differences

### iOS 26 Liquid Glass Floating Bar (`NowSpinningBar.swift`)

**Without Lickable** — single `.rect(cornerRadius: 20)` box, `GeometryReader` overlay, `38×38pt` / `36×38pt` buttons, `.caption2` text (112 LOC):
```swift
// without-lickable/Sources/Views/Player/NowSpinningBar.swift
Button { store.togglePlayPause() } label: {
    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
        .font(.body.weight(.semibold))
        .frame(width: 38, height: 38) // Below 44pt minimum touch target!
        .contentShape(Circle())
}
// ...
.overlay(alignment: .bottom) {
    GeometryReader { geo in
        Capsule().frame(width: max(0, geo.size.width * store.currentTrackProgress), height: 2.5)
    }
}
.glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
```

**With Lickable** — `GlassEffectContainer`, distinct `.capsule` readout + `52×52pt` `.circle` Liquid Glass transport controls, bare `Label` glyphs, AX-friendly `.lineLimit(1...2)` (80 LOC):
```swift
// with-lickable/Sources/Views/NowSpinningBar.swift
GlassEffectContainer(spacing: 10) {
    HStack(spacing: 10) {
        Button(action: onOpenQueue) {
            HStack(spacing: 10) {
                VinylSleeveArtwork(record: record, cornerRadius: 6, showTypography: false)
                    .frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(track?.title ?? record.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1...2)
                    Text("\(record.title) · \(record.artist)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1...2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(minHeight: 56)
        }
        .buttonStyle(.plain)
        .contentShape(.capsule)
        .glassEffect(.regular.interactive(), in: .capsule)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens Now Spinning and listening queue")

        Button { store.togglePlayPause() } label: {
            Label(store.isPlaying ? "Pause" : "Play",
                  systemImage: store.isPlaying ? "pause.fill" : "play.fill")
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .frame(width: 52, height: 52)
        }
        .buttonStyle(.plain)
        .contentShape(.circle)
        .glassEffect(.regular.interactive(), in: .circle)

        Button { store.nextTrack() } label: {
            Label("Next Track", systemImage: "forward.end.fill")
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .frame(width: 52, height: 52)
        }
        .buttonStyle(.plain)
        .contentShape(.circle)
        .glassEffect(.regular.interactive(), in: .circle)
    }
}
```

---

## Browse the Full Source Code
- **Without Lickable:** [`without-lickable/`](./without-lickable/) ([`Spindle.xcodeproj`](./without-lickable/Spindle.xcodeproj))
- **With Lickable:** [`with-lickable/`](./with-lickable/) ([`PRODUCT.md`](./with-lickable/PRODUCT.md) · [`BRAND.md`](./with-lickable/BRAND.md) · [`Spindle.xcodeproj`](./with-lickable/Spindle.xcodeproj))
