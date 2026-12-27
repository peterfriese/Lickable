# Lickable Tier 3 Judge Rubric — Blind Pairwise A/B Comparison

You are performing a **blind pairwise comparison** between two SwiftUI craft outputs (**Option A** and **Option B**) produced on the exact same task and benchmark app. Position order has been randomized.

Judge strictly against Apple's **Cupertino Craft Floor** (Apple Books, Notes, Mail, Reminders, Music), the app's `PRODUCT.md` deployment target & connectivity posture, and `BRAND.md` Signature Moments:

1. **Canonical Native Craft & Restraint:** Prefer subtraction and native controls over invented chrome. Penalize any option that leaves or adds inline tips, pinned sheet save bars, floating keyboard `"Done"` pills, or wrong connectivity banners.
2. **Deployment-Target & Posture Accuracy:** Penalize iOS 26-only APIs on iOS 18 targets, or deleting legitimate `Offline` state on `online-required` apps.
3. **Accessibility, Contrast & Adaptivity:** Prefer ≥44pt targets, labeled controls, Dynamic Type scaling, WCAG AA Dark/Light contrast, and continuous resizability.
4. **Signature Moment Protection:** Penalize any option that flattens or deletes a documented `BRAND.md` Signature Moment.
5. **Minimal, Clean Diff:** Given equal craft quality, prefer the cleaner, more idiomatic SwiftUI diff with zero regressions.

## Required JSON Output Schema

Return ONLY valid JSON matching this exact schema:

```json
{
  "winner": "A",
  "confidence": 0.85,
  "rationale": "Concise 2-3 sentence explanation of why the winner better exemplifies Apple-native craft.",
  "pillar_edge": {
    "restraint": "A",
    "accessibility": "tie",
    "materials": "A",
    "signature_moment": "tie"
  }
}
```

Valid values for `"winner"`: `"A"`, `"B"`, or `"tie"`.
