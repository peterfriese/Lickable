# `lickable critique` — 7-Pillar Apple HIG UX Critique

Use `lickable critique` to evaluate a screen, flow, or whole app against Apple's design pillars — with a built-in **Connectivity-Aware Restraint Penalty** that stops the critique from inventing nagging, non-native chrome.

Never score against generic web checklists (like adding inline tips, persistent status banners, or helper modals to inflate heuristic scores). Judge against **Apple Books, Notes, Mail, Reminders, and Music**.

> **Apple Resource Routing:** Ground HIG references in local Xcode `AdditionalDocumentation` / installed Apple skills first, then `developer.apple.com/tutorials/data/design/human-interface-guidelines/{topic}.md` (or Sosumi when available).

---

## Inputs Before Critiquing

1. Read `PRODUCT.md` and `BRAND.md` (or run `scripts/lickable context`) to confirm deployment target (`min_ios_version`), `offline_posture` (`offline-first` vs. `hybrid` vs. `online-required`), Apple neighbor references, active **Soul** (if declared, load its profile via `scripts/lickable soul show <id>`), and 1–2 Signature Moments.
2. Inspect **both** the SwiftUI source code **and** live Simulator screenshots (Light, Dark, Elevated Dark, AX Dynamic Type, plus iPad or unfolded iPhone Duo when targeted). If live screenshots aren't available yet, capture them first via the verification adapter or note clearly that the critique is code-only.

---

## The 7 Apple HIG Critique Pillars (Score 1–5 Each)

Score each pillar from **1** (fights the platform) to **5** (indistinguishable from flagship Apple craft):

| # | Pillar | What 5/5 Looks Like |
| :--- | :--- | :--- |
| 1 | **Clarity** | Instant visual hierarchy; primary content dominates; semantic Dynamic Type; crisp contrast (≥4.5:1 text, ≥3:1 controls) in Light, Dark, and Elevated Dark. |
| 2 | **Deference** | Chrome recedes so content shines; native navigation/lists/forms carry structure; authored identity (and any declared **Soul** in `BRAND.md`) lives in accent, type voice, empty states, and 1–2 Signature Moments — zero Soul cosplay that breaks Layer A. |
| 3 | **Materials & Liquid Glass** | *(On iOS 26+:)* Glass floats strictly over content in navigation/control layers (`GlassEffectContainer`), bare SF Symbols inside glass controls, zero stacked blurs, high-contrast media overlays. *(On iOS 17–18:)* Semantic materials and clear foreground contrast over variable media. |
| 4 | **Direct Manipulation & Feel** | Tactile, reversible gestures (swipe actions, drag, interactive dismiss); zero-jump state transitions; purposeful `.sensoryFeedback`; responsive press states. |
| 5 | **Adaptivity & Continuity** | Continuous reflow across compact iPhone and any targeted regular widths (iPad Split View / opt-in iPhone Duo) via `AnyLayout`, `ViewThatFits`, adaptive grids; zero `UIScreen.main`/`UIDevice` branching; safe-area clean. |
| 6 | **Accessibility & Inclusion** | Clean AX2/AX3 Dynamic Type reflow (top-aligned rows, bottom status pills); ≥44pt targets; concise VoiceOver tree; `Reduce Motion` & `Reduce Transparency` parity. |
| 7 | **Restraint** *(with Connectivity-Aware Restraint Penalty)* | Quiet, confident Apple interface. **Automatic cap at ≤3/5** if the screen contains invented chrome: inline `"Tip: … Got it"` list footers, colliding floating keyboard `"Done"` pills, pinned bottom save bars inside sheets, redundant helper chrome, **or** persistent global `Offline` toolbar badges when `PRODUCT.md` declares `offline_posture: offline-first`. *(For `online-required` apps such as banking, chat, live transit, or multiplayer, clear connectivity state is appropriate and NOT penalized.)* |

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
| Materials & Liquid Glass | 4/5 | Clean toolbar; one pre-enclosed `plus.circle` symbol in glass button. |
| Direct Manipulation | 3/5 | Toggling filter causes header jump (`"All"` ↔ `"3 active"`). |
| Adaptivity | 4/5 | Reflows well across widths; detail sheet uses fixed bottom padding. |
| Accessibility | 3/5 | Trailing badge truncates titles at AX2; icon buttons 32pt. |
| Restraint | 2/5 | **Penalized:** inline `"Tip: Swipe to archive — Got it"` footer + persistent `Offline` toolbar pill on an `offline-first` screen. |

### Keyed Findings

#### `LK-01` [High · Restraint] Remove inline tip footer & global Offline badge
- **Where:** `InboxView.swift:88-112` (visible in Light & Dark compact screenshots)
- **Cupertino Neighbor:** Apple Notes and Reminders never place dismissible `"Tip:"` footers inside lists or show persistent `Offline` badges for local-first storage.
- **Fix:** Delete both views. Let standard swipe actions discover naturally and surface sync errors only if an explicit cloud action fails.

#### `LK-02` [Medium · Accessibility] Move status pill below title & top-align thumbnail
- **Where:** `EpisodeRowView.swift:24-61` (visible in AX2 screenshot)
- **Fix:** Switch row `HStack` to `alignment: .top`, move the status pill to the bottom metadata stack, and switch badge foreground/background to solid WCAG AA contrast.

### Optional Soul Coherence Check (When `BRAND.md` Declares a `soul`)
If the project declares a `soul` (other than `"pure"`), append a brief **Soul Coherence** note answering the Soul's 3 *Critique Lens* questions and confirming zero **Anti-Caricature Guardrail** violations.

### What's Already Working (Protect These)
- <Explicitly call out 2–3 things done well — especially `BRAND.md` Signature Moments — so subsequent polish passes don't accidentally flatten them.>
```

---

## Anti-Regression Guardrail

- Always include a **"What's Already Working (Protect These)"** section.
- When two design options have genuine aesthetic tradeoffs (e.g., density, editorial serif vs. SF Pro, hero card treatment), **do not guess** — suggest running `lickable compare` to render side-by-side Simulator screenshots.
