# `lickable critique` — 7-Pillar Apple HIG UX Critique

Use `lickable critique` to evaluate a screen, flow, or whole app against Apple's design pillars — with a built-in **Restraint Penalty** that stops the critique from ever inventing nagging, non-native chrome.

Never score against generic web checklists (like pushing Nielsen heuristics from 3→4 by adding inline tips, status banners, or helper modals). Judge against **Apple Books, Notes, Mail, Reminders, and Music on iOS 27**.

---

## Inputs Before Critiquing

1. Read `PRODUCT.md` and `BRAND.md` (if present) so you know the app's offline posture, Apple neighbor reference, and 1–2 Signature Moments.
2. Inspect **both** the SwiftUI source code **and** live Simulator screenshots (Light, Dark, AX Dynamic Type, and unfolded iPhone Duo if applicable). If live screenshots aren't available yet, capture them first via the verification adapter or note clearly that the critique is code-only.

---

## The 7 Apple HIG Critique Pillars (Score 1–5 Each)

Score each pillar from **1** (fights the platform) to **5** (indistinguishable from flagship Apple craft):

| # | Pillar | What 5/5 Looks Like |
| :--- | :--- | :--- |
| 1 | **Clarity** | Instant visual hierarchy; primary content dominates; semantic Dynamic Type; crisp contrast (≥4.5:1 text, ≥3:1 controls) in Light, Dark, and Elevated Dark. |
| 2 | **Deference** | Chrome recedes so content shines; native navigation/lists/forms carry structure; authored identity lives in accent, type voice, empty states, and 1–2 signature moments. |
| 3 | **Liquid Glass & Materials** | Glass floats strictly over content in navigation/control layers (`GlassEffectContainer`), bare SF Symbols inside glass controls, zero stacked blurs, high-contrast media overlays. |
| 4 | **Direct Manipulation & Feel** | Tactile, reversible gestures (swipe actions, drag, interactive dismiss); zero-jump state transitions; purposeful `.sensoryFeedback`; responsive press states. |
| 5 | **Adaptivity & Continuity** | Continuous reflow from compact iPhone to unfolded iPhone Duo and iPad (`AnyLayout`, `ViewThatFits`, adaptive grids); zero `UIScreen.main`/`UIDevice` branching; safe-area clean. |
| 6 | **Accessibility & Inclusion** | Clean AX2/AX3 Dynamic Type reflow (top-aligned rows, bottom status pills); ≥44pt targets; concise VoiceOver tree; `Reduce Motion` & `Reduce Transparency` parity. |
| 7 | **Restraint** *(with Restraint Penalty)* | Quiet, confident Apple interface. **Automatic cap at ≤3/5** if the screen contains *any* invented chrome: inline `"Tip: … Got it"` list footers, global `Offline` toolbar badges on offline-first screens, colliding floating keyboard `"Done"` pills, pinned bottom save bars inside sheets, or redundant helper chrome. |

---

## Finding Format (`LK-01`, `LK-02`, …)

Every actionable critique item MUST have:
- **Keyed ID:** `LK-01`, `LK-02`, … (stable across discussion turns so the user can say *"Fix LK-01 and LK-03, skip LK-02"*).
- **Pillar & Severity:** `[Blocker | High | Medium | Polish]` + Pillar name.
- **Canonical Gate Check:** Explicitly state what Apple Books / Notes / Mail / Reminders / Music does in this exact situation.
- **Location:** Exact file path + symbol/line (and screenshot state where visible).
- **Concrete Proposal:** Prefer **subtraction or native replacement** over adding new UI elements. If a recommendation *adds* any visible chrome, justify why it passes the Restraint Rule (otherwise delete the recommendation).

### Example Output Structure
```markdown
## Lickable Critique — <Screen or Flow>

### Pillar Scorecard
| Pillar | Score | Summary |
| :--- | :---: | :--- |
| Clarity | 4/5 | Strong type hierarchy; status pills fail AA in Light Mode. |
| Deference | 3/5 | Custom `ScrollView` cards replace native `List(.insetGrouped)`. |
| Liquid Glass | 4/5 | Clean toolbar; one pre-enclosed `plus.circle` symbol in glass button. |
| Direct Manipulation | 3/5 | Toggling filter causes header jump (`"All"` ↔ `"3 active"`). |
| Adaptivity | 4/5 | Reflows well on Duo; detail sheet uses fixed bottom padding. |
| Accessibility | 3/5 | Trailing badge truncates titles at AX2; icon buttons 32pt. |
| Restraint | 2/5 | **Penalized:** inline `"Tip: Swipe to archive — Got it"` footer + global `Offline` toolbar pill on offline-first screen. |

### Keyed Findings

#### `LK-01` [High · Restraint] Remove inline tip footer & global Offline badge
- **Where:** `LibraryView.swift:88-112` (visible in Light & Dark compact screenshots)
- **Cupertino Neighbor:** Apple Notes and Reminders never place dismissible `"Tip:"` footers inside lists or show persistent `Offline` badges for local-first storage.
- **Fix:** Delete both views. Let standard swipe actions discover naturally and surface sync errors only if an explicit cloud action fails.

#### `LK-02` [Medium · Accessibility] Move status pill below title & top-align cover
- **Where:** `BookRowView.swift:24-61` (visible in AX2 screenshot)
- **Fix:** Switch row `HStack` to `alignment: .top`, move the status pill to the bottom metadata stack, and switch badge foreground/background to solid WCAG AA contrast.

### What's Already Working (Protect These)
- <Explicitly call out 2–3 things done well — especially `BRAND.md` Signature Moments — so subsequent polish passes don't accidentally flatten them.>
```

---

## Anti-Regression Guardrail

- Always include a **"What's Already Working (Protect These)"** section.
- When two design options have genuine aesthetic tradeoffs (e.g., density, editorial serif vs. SF Pro, hero card treatment), **do not guess** — suggest running `lickable compare` to render side-by-side Simulator screenshots.
