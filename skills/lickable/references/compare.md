# `lickable compare` — Native CoreGraphics A/B Contact Sheets & HTML Gallery

Use `lickable compare` whenever there is a genuine aesthetic or layout tradeoff (e.g., editorial serif vs. SF Pro headers, compact vs. airy row density, hero media treatment, 2-column vs. centered editorial layout) and **seeing both live on the Simulator side-by-side** beats guessing in prose.

For interactive live tapping directly inside the running Simulator (scrolling, springs, motion feel), use `lickable live` (`references/live.md`).

---

## When to Use `compare`

- **Good fit:** Genuine craft/brand tradeoffs — including auditioning two **Design Souls** side-by-side (e.g., `Dieter Rams` vs. `Matias Duarte`, see `references/soul.md`) — where both Variant A and Variant B pass the Cupertino Craft Floor.
- **Not needed:** Clear canonical violations (e.g., hardcoded hex ground vs. semantic `List(.insetGrouped)` — just fix the violation directly).

---

## Fast Component-Level Alternative: SwiftUI `#Preview` Variant Gallery

For isolated components (row layouts, badges, hero cards), add a temporary multi-variant `#Preview` before booting a full flow:

```swift
#Preview("A/B Comparison") {
    ScrollView {
        VStack(alignment: .leading, spacing: 24) {
            LabeledContent("Variant A — Current") { EmptyView() }
                .font(.caption.weight(.semibold))
            MyRowView(style: .current)

            LabeledContent("Variant B — Top-Aligned + Bottom Pill") { EmptyView() }
                .font(.caption.weight(.semibold))
            MyRowView(style: .proposed)
        }
        .padding()
    }
}
```

---

## Full-Screen Simulator Workflow

### 1. Define the Hypothesis & Keep the Diff Minimal
State in 2 lines what differs between **Variant A** and **Variant B**. Change only the variable under test.

### 2. Capture Matching Simulator Pairs
Save paired screenshots with identical filenames in two temporary folders (`variant-a/` and `variant-b/`):
- `compact-light.png` (Compact iPhone — Light)
- `compact-dark.png` (Compact iPhone — Dark)
- `ax2-light.png` (Compact iPhone — AX2 Dynamic Type)
- `ipad-split.png` or `duo-unfolded.png` *(when targeted)*

### 3. Generate Native Contact Sheets & Interactive HTML Review Gallery
Run Lickable's zero-dependency CoreGraphics compositor:

```bash
"<skill_dir>/scripts/lickable" compare \
  --a /tmp/compare/variant-a \
  --b /tmp/compare/variant-b \
  --label-a "Current" \
  --label-b "Proposed" \
  --title "Inbox Row Hierarchy A/B" \
  --output .lickable/compare
```

This emits:
- Labeled high-DPI side-by-side contact sheet PNGs (`compare-01-*.png`, …) rendered natively via CoreGraphics + CoreText + ImageIO
- A self-contained interactive HTML review gallery (`review-gallery.html`) with **Side-by-Side**, **A/B Wipe Slider**, **Spacebar Flip Toggle**, and the **7-Pillar Cupertino Craft Checklist**
- A ready-to-embed `comparison-summary.md`

### 4. Present Tradeoff Summary & Clean Up
Summarize **Clarity & Contrast**, **Deference & Restraint**, **Adaptivity / AX Scaling**, and give a clear recommendation. Once the user picks a winner, remove any temporary scaffolding and confirm a clean build.
