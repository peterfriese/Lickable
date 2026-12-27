# Lickable Eval-Based Hill-Climbing Suite (`evals/`)

Lickable uses a **4-tier evaluation and hill-climbing process** to measure and continuously improve its own `swift-syntax` AST rules (`cli/Sources/LickableRules`), always-on guardrails (`rules/AGENTS.md`), and progressive-disclosure playbooks (`skills/lickable/SKILL.md`, `references/*.md`) without overfitting or weakening Cupertino restraint.

---

## 4-Tier Evaluation Stack

| Tier | Engine | Signal Measured | Speed |
| :---: | :--- | :--- | :---: |
| **Tier 1** | `lickable eval tier1` (`LickableEval` Swift target) | AST Rule Macro-F1 across all 65 rules, Clean-App False Positive Rate (`FPR`), Asset Catalog WCAG contrast accuracy, `SKILL.md` / `AGENTS.md` line budgets & link integrity, `swift test` | ~2–5s |
| **Tier 2** | `evals/runner/run_agent_eval.py` | End-to-end coding agent runs on isolated copies of compilable SwiftUI benchmark apps (`FieldNotesApp`, `PulsePayApp`, `StageDeckApp`, holdout `ChronicleApp`) — Xcode build success, `lickable eval score` delta, Signature Moment & connectivity-posture invariants | ~1–3m |
| **Tier 3** | `evals/runner/judge.py` + `evals/rubrics/*.md` | Multi-trial LLM-as-a-Judge grading across the 7 Apple HIG pillars, Restraint cap (`≤ 3/5`), Critique quality, and randomized-position blind pairwise A/B win-rate vs. baseline | ~1–2m |
| **Tier 4** | `evals/runner/sim_verify.py` | Live iOS Simulator build & launch (`flowdeck` / `xcrun simctl`), Light / Dark / AX3 Dynamic Type screenshots, live VoiceOver AX tree audit (unlabelled & `<44pt` controls), and `lickable compare` visual contact sheets + HTML gallery | ~2–4m |

---

## Profiles & Composite Scoring (0–100)

- **`fast` (Tier 1 only):** `45%` Rule Macro-F1 · `30%` Clean-App Specificity (`1 - FPR`) · `15%` Contrast Accuracy · `10%` Skill Hygiene. Ideal for rapid rule climbing (`--target rules`).
- **`standard` (Tiers 1 + 2 + 3):** `25%` Tier 1 · `35%` Tier 2 Agent Craft Delta · `40%` Tier 3 LLM Rubric & Pairwise Win-Rate. Ideal for climbing playbooks & `SKILL.md` (`--target skills`).
- **`full` (Tiers 1 + 2 + 3 + 4):** `20%` Tier 1 · `25%` Tier 2 · `30%` Tier 3 Multimodal Judge · `25%` Tier 4 Simulator & VoiceOver AX Score.

---

## Anti-Overfitting & Hard Guardrails

Every candidate mutation is **automatically reverted** if any guardrail fails:

1. **Immutable Harness Enforcement:** Edits to `evals/corpus/**`, `evals/rubrics/**`, `evals/config.json`, `evals/runner/**`, or `cli/Sources/LickableEval/**` are rejected before scoring.
2. **Train vs. Frozen Holdout Split:** Failure diagnostics only ever read `evals/corpus/train/`. `evals/corpus/holdout/` runs periodically (every `K` kept commits) and at promotion to detect overfitting (`holdout_delta < -0.5` raises an overfit warning).
3. **Zero Test Regressions:** `swift test --package-path cli` must pass 100%.
4. **Clean-App FPR Ceiling:** Adversarial canonical SwiftUI fixtures must stay at `0.0000` FPR.
5. **Restraint & Signature Moment Vetoes:** Any invented chrome (`LK-R01`/`LK-R02`) or removed `BRAND.md` Signature Moment vetoes the candidate.
6. **Progressive-Disclosure Budget:** `SKILL.md <= 150` lines and `rules/AGENTS.md <= 60` lines.

---

## Quick Start

### 1. Deterministic Swift CLI Evals (Tier 1)
```bash
# Unified Tier 1 report on train or holdout
swift run --package-path cli lickable eval tier1 . --split train
swift run --package-path cli lickable eval tier1 . --split holdout

# Score any SwiftUI app deterministically (0-100)
swift run --package-path cli lickable eval score evals/corpus/train/apps/FieldNotesApp

# Audit SKILL.md & AGENTS.md budgets and playbook links
swift run --package-path cli lickable eval hygiene . --strict
```

### 2. Multi-Tier Evaluation Runner
```bash
# Fast deterministic profile
python3 evals/runner/evaluate.py --profile fast --split train

# Standard E2E + LLM Judge profile using local Claude or Antigravity CLI
python3 evals/runner/evaluate.py --profile standard --split train --backend claude --trials 2

# Full 4-tier profile (including live iOS Simulator screenshots, AX tree, and `lickable compare`)
python3 evals/runner/evaluate.py --profile full --split train --backend claude --trials 2
```

### 3. Autonomous Hill-Climbing Loop
See [PROGRAM.md](./PROGRAM.md) for the single-hypothesis optimization contract.

```bash
# Climb AST rules rapidly (fast profile, branch-isolated, holdout gate every 3 kept commits)
python3 evals/runner/hill_climb.py --profile fast --target rules --iterations 8 --backend claude

# Climb playbooks & SKILL.md (standard profile)
python3 evals/runner/hill_climb.py --profile standard --target skills --iterations 5 --backend claude

# Safe dry-run smoke test (no git branch or commits, deterministic mock backend)
python3 evals/runner/hill_climb.py --profile fast --target rules --iterations 2 --backend mock --dry-run
```

Every run writes:
- Experiment rows to `evals/results/ledger.tsv`
- Per-run `summary.md`, `summary.json`, and an interactive single-file SVG/HTML trajectory dashboard (`dashboard.html`) under `evals/results/runs/<run-id>/`
