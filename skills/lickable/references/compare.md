# `lickable compare` — Live Simulator A/B Visual Comparison

Use `lickable compare` whenever there is a genuine aesthetic or layout tradeoff (e.g., editorial serif vs. SF Pro headers, compact vs. airy row density, hero media treatment, 2-column vs. centered editorial layout) and guessing in prose would be inferior to **seeing both live on the Simulator side-by-side**.

---

## When to Use `compare`

- **Good fit:** Genuine craft/brand tradeoffs where both Option A and Option B pass the Cupertino Craft Floor (e.g., two legitimate Signature Moment treatments, typography voice variants, card density on iPad / regular width).
- **Not needed:** Clear canonical violations (e.g., hardcoded hex ground vs. semantic `List(.insetGrouped)` — just fix the violation directly).

---

## Step-by-Step Workflow

### 1. Define the Hypothesis & Keep the Diff Minimal
State in 2 lines what differs between **Variant A** (usually current baseline or conservative native option) and **Variant B** (proposed alternative). Change **only the variable under test** so the visual comparison stays honest.

### 2. Capture Variant A (Live Simulator)
Ensure the Simulator is navigated to the **exact same screen, scroll offset, and sample data** for both variants. Capture using the active verification adapter from `.lickable/env.json` (FlowDeck, PhoneRig, RocketSim, or `xcrun simctl io booted screenshot`):
- Compact iPhone — Light Mode (`variant-a-compact-light.png`)
- Compact iPhone — Dark Mode (`variant-a-compact-dark.png`)
- Stress state — AX2 Dynamic Type, iPad Split View, or unfolded iPhone Duo (whichever stresses the tradeoff most) (`variant-a-stress.png`)

### 3. Apply Variant B & Capture Matching Shots
Apply Variant B cleanly (e.g., via an isolated edit or temporary `#if DEBUG` toggle — avoid messy `git stash` flipping), rebuild, navigate to the **exact same screen and scroll position**, and capture the matching screenshots:
- `variant-b-compact-light.png`
- `variant-b-compact-dark.png`
- `variant-b-stress.png`

### 4. Render Side-by-Side Comparison Artifact
Present the paired screenshots cleanly so the user can compare A vs. B at a glance:
- Copy the PNGs into the artifact directory and write a concise Markdown comparison artifact (using side-by-side tables or carousels), or composite labeled side-by-side contact sheets natively using Swift + CoreGraphics/ImageIO (zero third-party Python/Node dependencies).
- Include a concise **Tradeoff Summary** covering:
  - **Clarity & Contrast** (Light + Dark)
  - **Deference & Restraint** (which lets content breathe more?)
  - **Adaptivity / AX Scaling** (which holds up better across widths and AX2?)
  - **Your Recommendation** (pick one clearly and say why, while letting the user make the final call).

### 5. Clean Up After Decision
- Once the user picks Variant A or Variant B, immediately remove any temporary toggle/diff for the rejected variant and verify the final working tree builds cleanly with zero leftover A/B scaffolding.
