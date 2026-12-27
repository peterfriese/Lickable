# `lickable audit` — AST Static Scan + Live Simulator Verification

Use `lickable audit` to get an objective, reproducible baseline of canonical compliance across both **Swift AST source analysis** and the **running iOS app**. Never guess visual state from Swift code alone.

> **Apple Resource Routing:** Check `.lickable/env.json` (or run `scripts/lickable doctor --json`) for local Xcode `AdditionalDocumentation/*.md` guides and installed Apple skills before citing API fixes. For HIG verification, consult `developer.apple.com/tutorials/data/design/human-interface-guidelines/{topic}.md` (or Sosumi when available).

---

## Phase 1: Deterministic Swift AST Static Scan

Run Lickable's SwiftSyntax static scanner against the target codebase:

```bash
"<skill_dir>/scripts/lickable" detect "<project_root>"
```

Useful flags:
- `--format json` for machine-readable triage
- `--severity warn` to focus on `error` + `warn` only
- `--strict` to exit non-zero on `error` findings
- `--ios-version 18.0` to override auto-detected deployment target
- `--licks core-ios,accessibility,restraint` to scope active rule packs (`scripts/lickable licks` shows auto-selected Licks)

### Triage Static Findings Against `BRAND.md` & `.lickable/ignores.json`
For every finding reported by `lickable detect`:
1. Check whether the file belongs to a documented **`BRAND.md` Signature Moment** (e.g., an intentional custom dark media backdrop). If so, mark it as **Documented Exception (Verify Visually)** — and optionally record a structured rationale with `scripts/lickable ignores add ...`.
2. Group remaining findings **by screen / feature module** (never as a giant undifferentiated list across dozens of files).
3. Prioritize findings that break **native contracts, adaptivity, accessibility, or (on iOS 26+) Liquid Glass** (`error` first, then `warn`).

---

## Phase 2: Live Simulator Verification Matrix

Build and launch the app on live iOS Simulators using the capability-ordered adapters from `.lickable/env.json` (or `scripts/lickable doctor --json`):
- **Build & Launch:** `flowdeck` → `xcodebuild` + `xcrun simctl`
- **VoiceOver AX Tree:** `rocketsim` → `phonerig` (`get_ui_tree`) → `flowdeck ui` → Xcode Accessibility Inspector
- **Screenshots & Appearance:** `flowdeck` → `phonerig` → `rocketsim` → `xcrun simctl io/ui`

### Default Verification Matrix (per audited screen)
Inspect every audited screen across the core states, adding iPad or iPhone Duo states based on `PRODUCT.md` / project targets:

| # | Device / Posture | Appearance | Dynamic Type | When Required | What to Inspect |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Compact iPhone** | **Light** | Default (Large) | Always | Native hierarchy, alignment, Restraint (no invented chrome), hit targets, glass clarity (iOS 26+) |
| 2 | **Compact iPhone** | **Dark** | Default (Large) | Always | Semantic surfaces (no hardcoded light hexes), badge contrast ≥4.5:1, dark media controls |
| 3 | **Compact iPhone (Sheet / Popover)** | **Elevated Dark** | Default (Large) | Always (if modal) | Elevated surface separation, canonical top-bar Cancel/Save, zero colliding keyboard pills |
| 4 | **Compact iPhone** | **Light or Dark** | **AX2 / AX3** | Always | Zero clipped titles, top-aligned row media, status pills wrapping cleanly, scrollable forms, ≥44pt targets |
| 5 | **iPad Split View / Regular Width** | **Light or Dark** | Default (Large) | When `targets_ipad: true` | Continuous resizability (`NavigationSplitView`/`AnyLayout`/adaptive grids), readable line lengths |
| 6 | **Unfolded iPhone Duo** | **Light or Dark** | Default (Large) | Opt-in (`targets_iphone_duo: true` or Duo target detected) | Fold/unfold state continuity, zero clipped/stretched rows, clean `ArrangementView`/split continuity |

### Live VoiceOver Accessibility Tree Check
Capture the live accessibility hierarchy on the audited screen and verify:
- Every interactive control has a concise, human-readable label (no raw SF Symbol names, no empty `"Button"`).
- Composite cards/rows are cleanly combined (no fragmented multi-stop card reading).
- Secondary row actions expose `.accessibilityAction` or standard swipe actions.
- Hit frames are ≥44×44pt (except standard inline text links).
- Purely decorative images/dividers are hidden from VoiceOver focus order.

---

## Phase 3: Structured Audit Report & Phased Plan

Present findings grouped **by screen** with severity, rule ID, file/line, and concrete canonical fix:

```markdown
## Lickable Audit Summary — <App Name>

- **Deployment Target & Active Licks:** iOS <version> · `core-ios`, `accessibility`, `restraint`[, `liquid-glass`, `iphone-duo`]
- **Static Scanner (`lickable detect`):** X errors, Y warnings, Z info (across N Swift files)
- **Live Matrix Checked:** Compact iPhone (Light / Dark / Elevated Dark / AX3) [+ iPad / iPhone Duo] + AX Tree
- **Restraint Violations Found:** <count>

### Screen 1: <ScreenName> (Recommended Phase 1)
- **[ERROR] `LK-S01` — Hardcoded surface + `.scrollContentBackground(.hidden)`** (`TransactionsView.swift:42`)
  - *Observed:* Custom cream ground breaks Elevated Dark contrast on presented sheets.
  - *Fix:* Remove `.scrollContentBackground(.hidden)` and adopt `.listStyle(.insetGrouped)`.
...
```

### Mandatory Remediation Rule
**Do NOT fix every screen in one commit.** Propose a **screen-by-screen phased remediation order** (Phase 1: highest-impact screen, Phase 2: next screen, …) and ask the user which phase to execute first (unless they already scoped the audit to a single screen).
