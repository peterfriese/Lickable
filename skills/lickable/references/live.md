# `lickable live` — Interactive In-App `#if DEBUG` Variant Switcher

Use `lickable live` when static screenshots aren't enough — e.g., when comparing live spring feel, scroll choreography, Liquid Glass refraction while scrolling, or typography density directly inside the running iOS Simulator.

**Core Contract:** All variant-switching scaffolding is strictly `#if DEBUG`, zero-dependency, and **automatically torn down** once the user picks the winning variant — leaving clean production SwiftUI source behind.

---

## Step 1: Define 2–3 Clean Variants

Keep every variant scoped to a single screen or component (e.g., `Variant A: Current`, `Variant B: Editorial Serif`, `Variant C: Compact Density` — or auditioning 2–3 **Design Souls** such as `Dieter Rams` vs. `Matias Duarte` vs. `Susan Kare` via `references/soul.md`). Never mix unrelated structural refactors into a live comparison.

## Step 2: Drop In the Temporary `#if DEBUG` Variant Harness

Place this self-contained helper in a temporary file (`LickableVariantHarness.swift`, clearly marked for deletion after selection):

```swift
#if DEBUG
import SwiftUI

struct LickableVariantHarness<Variant: CaseIterable & Identifiable & RawRepresentable, Content: View>: View
where Variant.RawValue == String, Variant.AllCases: RandomAccessCollection {
    @State private var selected: Variant
    @State private var isCollapsed = false
    let content: (Variant) -> Content

    init(initial: Variant, @ViewBuilder content: @escaping (Variant) -> Content) {
        _selected = State(initialValue: initial)
        self.content = content
    }

    var body: some View {
        content(selected)
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 8) {
                    if !isCollapsed {
                        Picker("Variant", selection: $selected) {
                            ForEach(Variant.allCases) { variant in
                                Text(variant.rawValue).tag(variant)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    Button {
                        withAnimation(.snappy) { isCollapsed.toggle() }
                    } label: {
                        Image(systemName: isCollapsed ? "slider.horizontal.3" : "chevron.down")
                            .frame(minWidth: 32, minHeight: 32)
                    }
                    .accessibilityLabel(isCollapsed ? "Show Variant Switcher" : "Hide Variant Switcher")
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .padding(.horizontal, 16)
                .padding(.bottom, 4)
            }
    }
}
#endif
```

Wrap the screen under evaluation:

```swift
#if DEBUG
private enum HeaderVariant: String, CaseIterable, Identifiable {
    case a = "A · Current"
    case b = "B · Serif"
    case c = "C · Compact"
    var id: String { rawValue }
}
#endif
```

## Step 3: Build, Launch & Iterate Live on Simulator

1. Build and launch on the target Simulator using the active adapter (`flowdeck run` or `xcodebuild` + `simctl`).
2. Let the user tap between `A`, `B`, and `C` interactively (and collapse the switcher pill via the chevron button to inspect full-screen balance without chrome).
3. Optionally capture matching screenshots for each variant and run `scripts/lickable compare` to archive a contact sheet + HTML gallery.

## Step 4: Clean Automatic Teardown (Mandatory)

Once the user chooses the winning variant:
1. Inline the winning variant cleanly into the production view.
2. Delete the temporary `HeaderVariant` enum, `#if DEBUG` wrapper, and `LickableVariantHarness.swift` completely.
3. Verify the project compiles cleanly and `scripts/lickable detect` reports zero leftover debug scaffolding.
