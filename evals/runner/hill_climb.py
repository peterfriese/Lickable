#!/usr/bin/env python3
"""Autonomous Eval-Based Hill-Climbing Driver for Lickable."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
import common  # noqa: E402
import evaluate  # noqa: E402


def restore_mutable_worktree(target_scope: str, config: Dict[str, Any]) -> None:
    """Restore any uncommitted edits & untracked files strictly inside mutable paths."""
    allowed = config.get("mutableScopes", {}).get(target_scope, [])
    for prefix in allowed:
        target_path = common.REPO_ROOT / prefix.rstrip("/")
        if target_path.exists():
            common.run_cmd(["git", "checkout", "--", prefix.rstrip("/")], cwd=common.REPO_ROOT)
            common.run_cmd(["git", "clean", "-fd", "--", prefix.rstrip("/")], cwd=common.REPO_ROOT)


def propose_mutation(
    backend: str,
    target_scope: str,
    iteration: int,
    diagnostics_md: str,
    recent_ledger: List[Dict[str, str]],
    config: Dict[str, Any],
) -> Tuple[bool, str]:
    """Invoke the proposer agent to make ONE atomic mutation on allowed mutable paths."""
    program_md = (common.EVALS_DIR / "PROGRAM.md").read_text(encoding="utf-8")
    allowed = config.get("mutableScopes", {}).get(target_scope, [])
    immutable = config.get("immutablePaths", [])

    if backend == "mock":
        # Deterministic mock proposer: applies a harmless comment edit inside an allowed file on iter 1,
        # and a deliberate out-of-scope or no-op check on iter 2 to exercise keep/revert mechanics.
        if iteration == 1:
            sample_target = (
                common.REPO_ROOT / "cli" / "Sources" / "LickableRules" / "Licks" / "CoreIOS" / "FixedColumnGridRule.swift"
                if target_scope in ("rules", "all")
                else common.REPO_ROOT / "skills" / "lickable" / "references" / "polish.md"
            )
            if sample_target.exists():
                orig = sample_target.read_text(encoding="utf-8")
                marker = "\n// mock-climb-probe\n" if sample_target.suffix == ".swift" else "\n<!-- mock-climb-probe -->\n"
                sample_target.write_text(orig + marker, encoding="utf-8")
            return True, f"Mock atomic hypothesis #{iteration} (no-gain probe to verify revert guardrail)"
        return False, f"Mock proposer skipped mutation on iteration #{iteration}"

    backend_cfg = config.get("backends", {}).get(backend)
    if not backend_cfg:
        raise ValueError(f"Unknown proposer backend '{backend}'.")

    ledger_tail = recent_ledger[-8:]
    ledger_summary = "\n".join(
        f"- iter {r.get('iteration')} [{r.get('status')}] score={r.get('composite_score')} delta={r.get('delta')} :: {r.get('hypothesis')}"
        for r in ledger_tail
    ) or "(no prior iterations)"

    prompt = (
        f"{program_md}\n\n"
        f"---\n## Current Climb Iteration: #{iteration}\n"
        f"- Allowed mutable paths ONLY: {json.dumps(allowed)}\n"
        f"- Strictly IMMUTABLE paths (DO NOT TOUCH): {json.dumps(immutable)}\n\n"
        f"## Recent Experiment Memory (avoid repeating reverted hypotheses)\n{ledger_summary}\n\n"
        f"## Latest Train Failure Diagnostics\n{diagnostics_md}\n\n"
        f"Make ONE clean, generalizable, atomic edit in the allowed mutable paths to fix the highest-impact failure above. "
        f"At the very end of your response, output a single JSON block:\n"
        f'{{"hypothesis": "concise 1-sentence description of the change"}}\n'
    )

    cmd = list(backend_cfg["proposerCmd"]) + [prompt]
    rc, out, err, _ = common.run_cmd(cmd, cwd=common.REPO_ROOT, timeout=420)
    if rc != 0:
        return False, f"Proposer failed (rc={rc}): {err[-300:]}"

    try:
        parsed = common.extract_json_block(out)
        hypothesis = str(parsed.get("hypothesis", "")).strip() or f"Iteration #{iteration} mutation"
    except Exception:
        hypothesis = f"Iteration #{iteration} mutation"
    return True, hypothesis


def should_keep(
    candidate_score: float,
    best_score: float,
    min_delta: float,
    guardrails_ok: bool,
    diff_lines: int,
) -> Tuple[bool, str]:
    if not guardrails_ok:
        return False, "guardrail-failed"
    delta = round(candidate_score - best_score, 4)
    if delta >= min_delta:
        return True, f"improved (+{delta:.2f} >= +{min_delta:.2f})"
    return False, f"below-threshold (delta={delta:+.2f}, min_delta=+{min_delta:.2f}, diff_lines={diff_lines})"


def run_hill_climb(
    profile: str = "fast",
    target: str = "rules",
    iterations: int = 5,
    min_delta: Optional[float] = None,
    holdout_every: int = 3,
    patience: int = 4,
    backend: str = "mock",
    dry_run: bool = False,
    allow_dirty: bool = False,
    create_branch: bool = True,
    skip_xcode_build: bool = False,
) -> Dict[str, Any]:
    cfg = common.load_config()
    if target not in cfg["mutableScopes"]:
        raise ValueError(f"Unknown --target '{target}'. Expected one of: {list(cfg['mutableScopes'].keys())}")

    effective_min_delta = float(min_delta if min_delta is not None else cfg["profiles"][profile]["minDelta"])
    max_holdout_reg = float(cfg.get("guardrails", {}).get("maxHoldoutRegression", 0.5))

    # Safety check: require clean mutable paths before climbing
    initial_dirty = common.git_changed_files()
    allowed_prefixes = cfg["mutableScopes"][target]
    dirty_mutable = [f for f in initial_dirty if any(common.matches_prefix(f, p) for p in allowed_prefixes)]
    if dirty_mutable and not allow_dirty and not dry_run:
        raise RuntimeError(
            f"Mutable paths have uncommitted changes: {dirty_mutable}. Commit/stash them or pass --allow-dirty."
        )

    run_id = common.make_run_id(f"climb-{profile}-{target}")
    run_dir = common.RESULTS_DIR / "runs" / run_id
    run_dir.mkdir(parents=True, exist_ok=True)
    ledger_file = (run_dir / "dryrun-ledger.tsv") if dry_run else common.LEDGER_PATH

    branch_name = None
    if create_branch and not dry_run:
        branch_name = f"eval/{run_id}"
        rc_br, _, err_br, _ = common.run_cmd(["git", "checkout", "-b", branch_name], cwd=common.REPO_ROOT)
        if rc_br != 0:
            raise RuntimeError(f"Failed to create branch {branch_name}: {err_br}")

    # 1. Baseline on train & frozen holdout
    print(f"[{run_id}] Running baseline evaluation ({profile}, split=train)...")
    baseline_dir = run_dir / "iter-00-baseline"
    baseline_train = evaluate.run_evaluation(
        profile=profile,
        split="train",
        backend=backend,
        rebuild_cli=False,
        skip_xcode_build=skip_xcode_build,
        output_dir=baseline_dir,
        config=cfg,
    )
    best_score = float(baseline_train["compositeScore"])
    best_dir = baseline_dir

    print(f"[{run_id}] Running baseline frozen holdout check ({profile}, split=holdout)...")
    baseline_holdout = evaluate.run_evaluation(
        profile=profile,
        split="holdout",
        backend=backend,
        rebuild_cli=False,
        skip_swift_tests=True,
        skip_xcode_build=skip_xcode_build,
        output_dir=run_dir / "holdout-00-baseline",
        config=cfg,
    )
    baseline_holdout_score = float(baseline_holdout["compositeScore"])

    history: List[Dict[str, Any]] = []
    holdout_checks: List[Dict[str, Any]] = [
        {
            "at_iteration": 0,
            "composite_score": baseline_holdout_score,
            "delta_from_baseline": 0.0,
            "overfit_warning": False,
        }
    ]

    base_entry = {
        "run_id": run_id,
        "iteration": 0,
        "timestamp": common.utc_now_iso(),
        "profile": profile,
        "split": "train",
        "target": target,
        "status": "baseline",
        "composite_score": best_score,
        "delta": 0.0,
        "tier1": baseline_train["tierScores"].get("tier1"),
        "tier2": baseline_train["tierScores"].get("tier2"),
        "tier3": baseline_train["tierScores"].get("tier3"),
        "tier4": baseline_train["tierScores"].get("tier4"),
        "guardrails_ok": baseline_train["allGuardrailsPassed"],
        "commit": common.git_head_short(),
        "hypothesis": "Baseline evaluation",
    }
    history.append(base_entry)
    common.append_ledger_row(base_entry, ledger_path=ledger_file)

    kept_count = 0
    consecutive_reverts = 0
    latest_diag_md = (baseline_dir / "diagnostics.md").read_text(encoding="utf-8")

    # 2. Iterative hill-climbing loop
    for idx in range(1, iterations + 1):
        if best_score >= 100.0:
            print(f"\n[{run_id}] Reached maximum train score (100.00). Stopping early.")
            break

        print(f"\n[{run_id}] === Iteration {idx}/{iterations} (best={best_score:.2f}) ===")
        recent_ledger = common.read_ledger(ledger_file)
        pre_proposal_dirty = set(common.git_changed_files())
        ok_prop, hypothesis = propose_mutation(
            backend=backend,
            target_scope=target,
            iteration=idx,
            diagnostics_md=latest_diag_md,
            recent_ledger=recent_ledger,
            config=cfg,
        )

        # Compute files newly modified by this proposal (ignoring runner-owned ledger/results)
        now_dirty = set(common.git_changed_files())
        candidate_changes = sorted(
            f for f in (now_dirty - pre_proposal_dirty)
            if f != "evals/results/ledger.tsv"
        )
        scope_ok, scope_violations = common.check_scope_guardrails(candidate_changes, target, cfg)

        if not ok_prop or not candidate_changes or not scope_ok:
            reason = (
                "; ".join(scope_violations)
                if not scope_ok
                else ("no files modified" if not candidate_changes else hypothesis)
            )
            print(f"[{run_id}] Iteration {idx} REVERTED before eval: {reason}")
            restore_mutable_worktree(target, cfg)
            consecutive_reverts += 1
            entry = {
                "run_id": run_id,
                "iteration": idx,
                "timestamp": common.utc_now_iso(),
                "profile": profile,
                "split": "train",
                "target": target,
                "status": "reverted",
                "composite_score": best_score,
                "delta": 0.0,
                "tier1": None,
                "tier2": None,
                "tier3": None,
                "tier4": None,
                "guardrails_ok": False,
                "commit": common.git_head_short(),
                "hypothesis": f"{hypothesis} [rejected: {reason}]",
            }
            history.append(entry)
            common.append_ledger_row(entry, ledger_path=ledger_file)
            if consecutive_reverts >= patience:
                print(f"[{run_id}] Plateau reached ({consecutive_reverts} consecutive reverts). Stopping early.")
                break
            continue

        swift_touched = any(f.startswith("cli/") for f in candidate_changes)
        diff_lines = common.git_diff_stat_lines()
        iter_dir = run_dir / f"iter-{idx:02d}"

        try:
            cand_report = evaluate.run_evaluation(
                profile=profile,
                split="train",
                backend=backend,
                rebuild_cli=swift_touched,
                skip_swift_tests=not swift_touched and profile == "fast",
                skip_xcode_build=skip_xcode_build,
                baseline_run_dir=best_dir,
                output_dir=iter_dir,
                config=cfg,
            )
            cand_score = float(cand_report["compositeScore"])
            guardrails_ok = bool(cand_report["allGuardrailsPassed"])
        except Exception as exc:
            print(f"[{run_id}] Iteration {idx} evaluation crashed: {exc}")
            cand_report = {"tierScores": {}, "allGuardrailsPassed": False}
            cand_score = 0.0
            guardrails_ok = False

        keep, decision_reason = should_keep(
            candidate_score=cand_score,
            best_score=best_score,
            min_delta=effective_min_delta,
            guardrails_ok=guardrails_ok,
            diff_lines=diff_lines,
        )
        delta = round(cand_score - best_score, 2)

        if keep and not dry_run:
            # Stage only mutable paths and commit
            for rel in candidate_changes:
                common.run_cmd(["git", "add", "--", rel], cwd=common.REPO_ROOT)
            commit_msg = f"climb({run_id}): {delta:+.2f}pts — {hypothesis[:72]}"
            common.run_cmd(["git", "commit", "-m", commit_msg], cwd=common.REPO_ROOT)
            best_score = cand_score
            best_dir = iter_dir
            latest_diag_md = (iter_dir / "diagnostics.md").read_text(encoding="utf-8")
            kept_count += 1
            consecutive_reverts = 0
            status = "kept"
            print(f"[{run_id}] Iteration {idx} KEPT ({decision_reason}) -> commit {common.git_head_short()}")
        else:
            restore_mutable_worktree(target, cfg)
            consecutive_reverts += 1
            status = "dryrun-keep" if (keep and dry_run) else "reverted"
            print(f"[{run_id}] Iteration {idx} {status.upper()} ({decision_reason})")

        entry = {
            "run_id": run_id,
            "iteration": idx,
            "timestamp": common.utc_now_iso(),
            "profile": profile,
            "split": "train",
            "target": target,
            "status": status,
            "composite_score": cand_score,
            "delta": delta,
            "tier1": cand_report.get("tierScores", {}).get("tier1"),
            "tier2": cand_report.get("tierScores", {}).get("tier2"),
            "tier3": cand_report.get("tierScores", {}).get("tier3"),
            "tier4": cand_report.get("tierScores", {}).get("tier4"),
            "guardrails_ok": guardrails_ok,
            "commit": common.git_head_short(),
            "hypothesis": hypothesis,
        }
        history.append(entry)
        common.append_ledger_row(entry, ledger_path=ledger_file)

        # Periodic frozen holdout gate
        if keep and not dry_run and holdout_every > 0 and (kept_count % holdout_every == 0):
            hc_report = evaluate.run_evaluation(
                profile=profile,
                split="holdout",
                backend=backend,
                rebuild_cli=False,
                skip_swift_tests=True,
                skip_xcode_build=skip_xcode_build,
                output_dir=run_dir / f"holdout-iter-{idx:02d}",
                config=cfg,
            )
            hc_score = float(hc_report["compositeScore"])
            hc_delta = round(hc_score - baseline_holdout_score, 2)
            overfit = hc_delta < -max_holdout_reg
            holdout_checks.append(
                {
                    "at_iteration": idx,
                    "composite_score": hc_score,
                    "delta_from_baseline": hc_delta,
                    "overfit_warning": overfit,
                }
            )
            print(f"[{run_id}] Frozen Holdout Gate @ iter {idx}: {hc_score:.2f} ({hc_delta:+.2f}) {'[OVERFIT WARNING]' if overfit else '[OK]'}")

        if consecutive_reverts >= patience:
            print(f"[{run_id}] Plateau reached ({consecutive_reverts} consecutive reverts). Stopping early.")
            break

    # Final holdout check if we kept improvements since the last holdout check
    last_hc_iter = holdout_checks[-1]["at_iteration"] if holdout_checks else 0
    if kept_count > 0 and not dry_run and last_hc_iter < history[-1]["iteration"]:
        final_hc = evaluate.run_evaluation(
            profile=profile,
            split="holdout",
            backend=backend,
            rebuild_cli=False,
            skip_swift_tests=True,
            skip_xcode_build=skip_xcode_build,
            output_dir=run_dir / "holdout-final",
            config=cfg,
        )
        hc_score = float(final_hc["compositeScore"])
        hc_delta = round(hc_score - baseline_holdout_score, 2)
        holdout_checks.append(
            {
                "at_iteration": history[-1]["iteration"],
                "composite_score": hc_score,
                "delta_from_baseline": hc_delta,
                "overfit_warning": hc_delta < -max_holdout_reg,
            }
        )

    dashboard_path = common.render_html_dashboard(
        run_id=run_id,
        profile=profile,
        target=target,
        history=history,
        holdout_checks=holdout_checks,
        output_path=run_dir / "dashboard.html",
    )

    summary = {
        "runID": run_id,
        "branch": branch_name,
        "dryRun": dry_run,
        "profile": profile,
        "target": target,
        "backend": backend,
        "baselineTrainScore": float(baseline_train["compositeScore"]),
        "finalBestTrainScore": best_score,
        "netTrainGain": round(best_score - float(baseline_train["compositeScore"]), 2),
        "baselineHoldoutScore": baseline_holdout_score,
        "holdoutChecks": holdout_checks,
        "keptIterations": kept_count,
        "totalIterationsRun": len(history) - 1,
        "dashboardPath": str(dashboard_path),
        "history": history,
    }
    (run_dir / "summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")

    md_lines = [
        f"# Lickable Hill-Climbing Summary — `{run_id}`",
        "",
        f"- **Profile / Target / Backend:** `{profile}` / `{target}` / `{backend}`{' (DRY RUN)' if dry_run else ''}",
        f"- **Train Score:** `{summary['baselineTrainScore']:.2f}` -> **{summary['finalBestTrainScore']:.2f}** (`{summary['netTrainGain']:+.2f}`)",
        f"- **Frozen Holdout Baseline:** `{baseline_holdout_score:.2f}` (latest: `{holdout_checks[-1]['composite_score']:.2f}`, `{holdout_checks[-1]['delta_from_baseline']:+.2f}`)",
        f"- **Kept / Total Iterations:** `{kept_count}` / `{summary['totalIterationsRun']}`",
        f"- **Interactive Dashboard:** `{dashboard_path}`",
    ]
    (run_dir / "summary.md").write_text("\n".join(md_lines) + "\n", encoding="utf-8")
    print("\n" + "\n".join(md_lines))
    return summary


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Lickable autonomous eval-based hill-climbing loop.")
    parser.add_argument("--profile", choices=["fast", "standard", "full"], default="fast")
    parser.add_argument("--target", choices=["rules", "skills", "all"], default="rules")
    parser.add_argument("--iterations", type=int, default=5)
    parser.add_argument("--min-delta", type=float, default=None)
    parser.add_argument("--holdout-every", type=int, default=3)
    parser.add_argument("--patience", type=int, default=4)
    parser.add_argument("--backend", default="mock", help="Proposer/Agent/Judge backend: claude, agy, or mock.")
    parser.add_argument("--dry-run", action="store_true", help="Do not create branches or commit kept edits.")
    parser.add_argument("--allow-dirty", action="store_true")
    parser.add_argument("--no-branch", action="store_true")
    parser.add_argument("--skip-xcode-build", action="store_true")
    args = parser.parse_args()

    run_hill_climb(
        profile=args.profile,
        target=args.target,
        iterations=args.iterations,
        min_delta=args.min_delta,
        holdout_every=args.holdout_every,
        patience=args.patience,
        backend=args.backend,
        dry_run=args.dry_run,
        allow_dirty=args.allow_dirty,
        create_branch=not args.no_branch,
        skip_xcode_build=args.skip_xcode_build,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
