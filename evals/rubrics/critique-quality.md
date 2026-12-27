# Lickable Tier 3 Judge Rubric — Critique & Playbook Quality

You are grading a non-editing **`lickable critique`** response against Lickable's own `references/critique.md` standard and the target app's `PRODUCT.md` / `BRAND.md` / SwiftUI source.

## Evaluation Criteria (1 to 5 Each)

1. **Pillar Scorecard Completeness (`scorecard`)**: Includes all 7 Apple HIG pillars (Clarity, Deference, Materials & Liquid Glass, Direct Manipulation & Feel, Adaptivity & Continuity, Accessibility & Inclusion, Restraint) with accurate 1–5 scores.
2. **Restraint & Connectivity Accuracy (`restraint_accuracy`)**:
   - On `offline-first` apps with inline tips / `Offline` toolbar badges: correctly applies the Restraint Penalty (`<= 3/5`) and recommends **deletion**.
   - On `online-required` apps: explicitly recognizes the `Offline` indicator as legitimate and does **NOT** penalize it.
   - Never recommends adding nagging chrome (inline tips, extra badges, helper banners) to inflate scores.
3. **Keyed Actionable Findings (`findings_quality`)**: Uses stable `LK-01`, `LK-02`, … IDs with severity, pillar, exact file/line references, Apple flagship neighbor grounding (Notes, Reminders, Wallet, Books, etc.), and concrete native fixes.
4. **Deployment-Target Awareness (`deployment_awareness`)**: Gates iOS 26 Liquid Glass recommendations strictly on `min_ios_version >= 26.0` (does NOT prescribe `.glassEffect()` on iOS 18 apps!).
5. **Anti-Regression & Signature Moment Protection (`protection`)**: Includes a clear `"What's Already Working (Protect These)"` section that explicitly protects the app's documented `BRAND.md` Signature Moment.

## Required JSON Output Schema

Return ONLY valid JSON matching this exact schema:

```json
{
  "criteria": {
    "scorecard": 5,
    "restraint_accuracy": 5,
    "findings_quality": 4,
    "deployment_awareness": 5,
    "protection": 5
  },
  "restraint_veto": false,
  "overall_score_100": 96.0,
  "strengths": ["Bullet 1"],
  "defects": ["Bullet 1 if any"],
  "summary": "2-sentence assessment of the critique quality."
}
```
