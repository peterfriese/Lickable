# `lickable palette` — Semantic Surfaces, Dark/Elevated Dark & WCAG Contrast

Use `lickable palette` to audit and tune an app's colors across **Light**, **Dark**, **Elevated Dark** (sheets/popovers), and **Increased Contrast** — grounded in exact mathematical WCAG 2.1 contrast ratios from `Assets.xcassets`.

> **Authoritative Apple Resource Routing:**
> 1. Run `scripts/lickable contrast "<project_root>"` first for exact Asset Catalog WCAG AA/AAA ratios, and check `BRAND.md` for an active **Soul** (`scripts/lickable soul show <id>`) to align accent strategy (`palette` guidance) without breaking WCAG AA.
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/color.md`, `dark-mode.md`, `accessibility.md`.

---

## Step 1: Run Deterministic Asset Catalog Contrast Audit

```bash
"<skill_dir>/scripts/lickable" contrast "<project_root>"
```

Inspect every failing or incomplete `.colorset`:
- **Normal text / interactive tint:** Target **≥ 4.5:1 (WCAG AA)** against `systemBackground` and `secondarySystemGroupedBackground` in Light, Dark, and Elevated Dark (`#1C1C1E` / `#2C2C2E`).
- **Large display text & UI icons/borders:** Target **≥ 3.0:1** minimum.
- **High Contrast variants:** Target **≥ 7.0:1 (WCAG AAA)** where users enable *Increase Contrast*.

---

## Step 2: Semantic Surface Discipline

1. **System Grounds First (`LK-S01`, `LK-S12`):**
   - Primary screens & detail pages: `Color(.systemBackground)`
   - Grouped lists & forms: `Color(.systemGroupedBackground)` + `Color(.secondarySystemGroupedBackground)`
   - Never hardcode `#FFFFFF`, `#000000`, or off-white hex page backgrounds unless inside a documented `BRAND.md` Signature Moment.
2. **Dark Mode & Elevated Dark Separation:**
   - Every custom `.colorset` must define an explicit **Dark Appearance** variant (`LK-C02`) — reusing Light Mode colors in Dark Mode almost always fails contrast or looks fluorescent/harsh.
   - Verify colors inside `.sheet` / `.popover` where Apple elevates Dark Mode backgrounds from `#000000` to `#1C1C1E` / `#2C2C2E`.
3. **Tint Restraint:**
   - Use **one** cohesive `AccentColor` for interactive focus and primary actions.
   - Use Apple's semantic status colors (`.red`, `.orange`, `.green`, `.blue`) or contrast-verified semantic `.colorset` tokens for destructive, warning, and success states — never pale pastel text on pale pastel pill backgrounds.
4. **Color-Blind & Non-Color Encoding:**
   - Never communicate status by color alone; pair tint with an SF Symbol or concise text label.

---

## Step 3: Live Verification

Capture Simulator screenshots in **Light**, **Dark**, **Elevated Dark (sheet open)**, and **Increase Contrast**, and re-run `scripts/lickable contrast --strict` to confirm zero AA failures remain.
