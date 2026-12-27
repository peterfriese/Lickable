# Lickable Hill-Climbing Program (`evals/PROGRAM.md`)

> Autonomous & agent-assisted optimization manual for systematically improving **Lickable** via reproducible 4-tier evaluations.

---

## 1. Objective

Maximize the **Composite Lickable Eval Score (0–100)** on the `train` split while strictly maintaining generalization on the frozen `holdout` split and obeying all **non-compensatory guardrails**.

## 2. Mutable vs. Immutable Surfaces

### Allowed Mutable Targets (based on `--target`)
- **`rules`:** `cli/Sources/LickableRules/**` and `cli/Tests/LickableRulesTests/**`
- **`skills`:** `skills/lickable/SKILL.md`, `skills/lickable/references/**/*.md`, and `rules/AGENTS.md`
- **`all`:** Both `rules` and `skills`

### Strictly Immutable During Climbing (NEVER EDIT)
- `evals/corpus/**` (train & holdout fixtures, apps, and tasks)
- `evals/rubrics/**`
- `evals/config.json`
- `evals/runner/**`
- `cli/Sources/LickableEval/**`

Any candidate touching an immutable path is immediately rejected and reverted by the driver.

## 3. Single-Hypothesis Discipline

Every hill-climbing iteration MUST follow this loop:

1. **Inspect Diagnostics (`train` only):** Read the ranked `FailureDiagnostics` from the latest run (top clean-app false positives, lowest-F1 rules, lowest-scoring HIG rubric pillars, Restraint violations, or AX tree defects). **Never inspect `holdout` failures during climbing.**
2. **Consult Prior Ledger (`evals/results/ledger.tsv`):** Avoid repeating hypotheses that were already reverted.
3. **Formulate ONE Atomic Hypothesis:** Target a single root cause with a clean, generalizable fix — never fixture-specific hacks (e.g., never match fixture filenames or literal benchmark strings!).
   - *Good rule hypothesis:* "Update `UnlabelledIconButtonRule` (`LK-X01`) to detect `Button(action: ...) { Image(systemName: ...) }` in addition to trailing-closure `Button { ... } label: { ... }`."
   - *Good playbook hypothesis:* "Clarify `references/harden.md` so online-required apps explicitly retain connectivity indicators while offline-first apps remove them."
   - *Bad (forbidden) hypothesis:* "Hardcode `FieldNotesApp` or `FlawedAdaptivityView` in rule logic."
4. **Apply Minimal Edit:** Keep diffs focused and add a matching unit test in `LickableRulesTests` whenever tightening or fixing an AST rule.
5. **Evaluate & Decide:**
   - **KEEP** (git commit on climb branch) iff:
     - All hard guardrails pass (`swift test` 100%, `cleanAppFPR <= maxCleanAppFPR`, line budgets OK, zero Restraint veto, zero Signature Moment removed), AND
     - `score_delta >= min_delta` (or exact tie with strictly fewer lines/tokens).
   - **REVERT** (git restore mutable paths) otherwise, while preserving the ledger row and diagnostic summary as negative memory.

## 4. Holdout Generalization & Stopping Criteria

- Run the frozen `holdout` split every `K` kept commits (default `K = 3`) and at the end of the climb session.
- If `holdout` regresses by more than `0.5` points relative to baseline while `train` increases, **flag overfitting** and inspect the recent commits before promoting the branch to `main`.
- Stop early if `P` consecutive iterations (default `P = 4`) are reverted without improvement (plateau reached).
