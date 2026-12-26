# `lickable audit` — Deterministic Static Scan + Live Simulator Verification

Use `lickable audit` to get an objective, reproducible baseline of canonical compliance across both **source code** and the **running iOS app**. Never guess visual state from Swift code alone.

---

## Phase 1: Deterministic Static Scan

Run Lickable's zero-dependency POSIX/bash scanner against the target SwiftUI source tree:

```bash
"<skill_dir>/scripts/swiftui-audit-scan.sh" "<project_root>"
```

Optional flags:
- `--format json` for machine-readable triage
- `--severity warn` to focus on `error` + `warn` only
- `--strict` to exit non-zero on `error` findings

### Triage Static Findings Against `BRAND.md`
For every finding reported by the scanner:
1. Check whether the file is inside a documented **`BRAND.md` Signature Moment** (e.g., an intentional custom dark media backdrop). If so, mark it as **Documented Exception (Verify Visually)** rather than an automatic violation.
2. Group remaining findings **by screen / feature module** (never as a giant undifferentiated list of 40 files).
3. Prioritize findings that break **native contracts, adaptivity, accessibility, or iOS 26/27 Liquid Glass** (`error` first, then `warn`).

---

## Phase 2: Live Simulator Verification Matrix

Build and launch the app on live iOS Simulators. Use the highest-priority verification adapter available in the current environment:

1. **FlowDeck** (`flowdeck` skill / CLI): `flowdeck build`, `flowdeck run`, `flowdeck simulator screenshot`, `flowdeck ui ...`
2. **RocketSim** (`rocketsim` skill / CLI): accessibility snapshots (`rocketsim snapshot`), element taps, screen-hash race protection
3. **PhoneRig** (`phonerig` MCP): `list_devices`, `boot_device`, `launch_app`, `screenshot`, `get_ui_tree`, `tap`
4. **Xcode CLI Fallback**: `xcodebuild` + `xcrun simctl boot`, `xcrun simctl ui <udid> appearance dark|light`, `xcrun simctl io <udid> screenshot <path>`

### Minimum Verification Matrix (per audited screen)
Inspect the target screen(s) across **all 5 states**:

| # | Device / Posture | Appearance | Dynamic Type | What to Inspect |
| :--- | :--- | :--- | :--- | :--- |
| 1 | **Compact iPhone** (e.g., iPhone 17 / 17 Pro) | **Light** | Default (Large) | Native hierarchy, alignment, Restraint (no invented chrome), glass clarity, hit targets |
| 2 | **Compact iPhone** | **Dark** | Default (Large) | Semantic surfaces (no hardcoded light hexes), badge contrast ≥4.5:1, dark media controls |
| 3 | **Compact iPhone (Sheet / Popover open)** | **Elevated Dark** | Default (Large) | Elevated surface separation, canonical top-bar Cancel/Save, zero colliding keyboard pills |
| 4 | **Unfolded iPhone Duo** (or iPad Split View if Duo runtime unavailable) | **Light or Dark** | Default (Large) | Continuous resizability (`AnyLayout`/`ViewThatFits`/adaptive grids), zero clipped or stretched rows, clean `ArrangementView`/split continuity |
| 5 | **Compact iPhone** | **Light or Dark** | **AX2 / AX3 (Accessibility Extra Large)** | Zero clipped titles, top-aligned row media, status pills wrapping cleanly to bottom row, scrollable forms, ≥44pt targets |

### Live VoiceOver Accessibility Tree Check
Capture the live accessibility hierarchy (via RocketSim snapshot, FlowDeck UI tree, PhoneRig `get_ui_tree`, or Xcode Accessibility Inspector) on the audited screen and verify:
- Every interactive control has a concise, human-readable label (no raw SF Symbol names, no `"Button"` with empty label).
- Composite cards/rows are cleanly combined (no 6-stop fragmentation per card).
- Secondary row actions expose `.accessibilityAction` or standard swipe actions.
- Hit frames are ≥44×44pt (except standard inline text links).
- No decorative images or duplicate badges pollute the VoiceOver focus order.

---

## Phase 3: Structured Audit Report & Phased Plan

Present findings grouped **by screen** with severity, rule ID, file/line, and concrete canonical fix:

```markdown
## Lickable Audit Summary — <App Name>

- **Static Scanner:** X errors, Y warnings, Z info (across N Swift files)
- **Live Matrix Checked:** Compact iPhone (Light / Dark / Elevated Dark / AX3) + Unfolded iPhone Duo + AX Tree
- **Restraint Violations Found:** <count>

### Screen 1: <ScreenName> (Recommended Phase 1)
- **[ERROR] `LK-S01` — Hardcoded surface + `.scrollContentBackground(.hidden)`** (`LibraryView.swift:42`)
  - *Observed:* Custom cream ground breaks Elevated Dark contrast on presented sheets.
  - *Fix:* Remove `.scrollContentBackground(.hidden)` and adopt `.listStyle(.insetGrouped)`.
...
```

### Mandatory Remediation Rule
**Do NOT fix every screen in one commit.** Propose a **screen-by-screen phased remediation order** (Phase 1: highest-impact screen, Phase 2: next screen, …) and ask the user which phase to execute first (unless they already scoped the audit to a single screen).
