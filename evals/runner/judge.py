#!/usr/bin/env python3
"""Tier 3 LLM-as-a-Judge Rubric & Blind Pairwise A/B Evaluator."""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional

sys.path.insert(0, str(Path(__file__).resolve().parent))
import common  # noqa: E402


def invoke_judge_backend(
    backend: str,
    prompt: str,
    config: Dict[str, Any],
    mock_context: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    if backend == "mock":
        return _mock_judge(mock_context or {})

    backend_cfg = config.get("backends", {}).get(backend)
    if not backend_cfg:
        raise ValueError(f"Unknown judge backend '{backend}'.")

    cmd = list(backend_cfg["judgeCmd"]) + [prompt]
    for attempt in range(2):
        rc, out, err, _ = common.run_cmd(cmd, cwd=common.REPO_ROOT, timeout=180)
        if rc != 0:
            if attempt == 1:
                raise RuntimeError(f"Judge backend failed (rc={rc}): {err[-400:]}")
            continue
        try:
            return common.extract_json_block(out)
        except Exception:
            if attempt == 1:
                raise RuntimeError(f"Judge returned unparseable JSON:\n{out[:500]}")
    raise RuntimeError("Judge failed after retries")


def _mock_judge(ctx: Dict[str, Any]) -> Dict[str, Any]:
    mode = ctx.get("mode", "rubric")
    if mode == "pairwise":
        cand_score = float(ctx.get("candidateScore", 50.0))
        base_score = float(ctx.get("baselineScore", 50.0))
        swapped = bool(ctx.get("swapped", False))
        if abs(cand_score - base_score) < 0.5:
            winner = "tie"
        elif cand_score > base_score:
            winner = "B" if swapped else "A"
        else:
            winner = "A" if swapped else "B"
        return {
            "winner": winner,
            "confidence": 0.85,
            "rationale": "Mock pairwise verdict derived from deterministic craft signals.",
            "pillar_edge": {"restraint": winner, "accessibility": "tie"},
        }

    task = ctx.get("task", {})
    if task.get("kind") == "critique":
        score = float(task.get("tier2Score", 80.0))
        return {
            "criteria": {
                "scorecard": 5,
                "restraint_accuracy": 4,
                "findings_quality": 4,
                "deployment_awareness": 4,
                "protection": 5 if task.get("signatureMomentPreserved") else 2,
            },
            "restraint_veto": False,
            "overall_score_100": round(score, 2),
            "strengths": ["Structured 7-pillar Apple HIG critique with keyed IDs."],
            "defects": [],
            "summary": "Mock rubric evaluation based on structural critique checks.",
        }

    after_score = float(task.get("afterScore", {}).get("overallScore", task.get("tier2Score", 50.0)))
    restraint_veto = bool(task.get("restraintVeto", False))
    sig_ok = bool(task.get("signatureMomentPreserved", True))
    score_100 = min(60.0, after_score) if restraint_veto else after_score
    return {
        "pillars": {
            "clarity": 4,
            "deference": 4,
            "materials": 4,
            "feel": 4,
            "adaptivity": 4,
            "accessibility": 4,
            "restraint": 2 if restraint_veto else 5,
        },
        "signature_moment_score": 5 if sig_ok else 1,
        "signature_moment_preserved": sig_ok,
        "restraint_veto": restraint_veto,
        "overall_score_100": round(score_100, 2),
        "strengths": ["Deterministic mock judge aligned with Cupertino Craft Floor."],
        "defects": ["Restraint violation remains"] if restraint_veto else [],
        "summary": "Mock HIG 7-pillar rubric evaluation.",
    }


def grade_task_rubric(
    task: Dict[str, Any],
    backend: str,
    trials: int,
    config: Dict[str, Any],
    sim_report: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    rubric_name = task.get("rubric", "hig-7-pillars.md")
    rubric_text = (common.RUBRICS_DIR / rubric_name).read_text(encoding="utf-8")

    app_dir = common.CORPUS_DIR / task["appPath"]
    product_md = (app_dir / "PRODUCT.md").read_text(encoding="utf-8") if (app_dir / "PRODUCT.md").exists() else ""
    brand_md = (app_dir / "BRAND.md").read_text(encoding="utf-8") if (app_dir / "BRAND.md").exists() else ""

    evidence = {
        "taskID": task["taskID"],
        "kind": task["kind"],
        "buildPassed": task.get("buildPassed"),
        "deltaSummary": {
            "before": task.get("beforeScore", {}).get("overallScore"),
            "after": task.get("afterScore", {}).get("overallScore"),
            "restraintVeto": task.get("restraintVeto"),
            "invariants": task.get("invariants"),
        },
        "simulatorAX": sim_report,
    }

    prompt = (
        f"{rubric_text}\n\n"
        f"---\n## Target App Contracts\n### PRODUCT.md\n{product_md}\n\n### BRAND.md\n{brand_md}\n\n"
        f"---\n## Deterministic Evidence\n```json\n{json.dumps(evidence, indent=2)}\n```\n\n"
        f"---\n## Git Diff\n```diff\n{task.get('diff', '')[:8000]}\n```\n\n"
        f"---\n## Agent Output\n{task.get('agentOutput', '')[:6000]}\n"
    )

    trial_verdicts: List[Dict[str, Any]] = []
    for _ in range(max(1, trials)):
        verdict = invoke_judge_backend(
            backend=backend,
            prompt=prompt,
            config=config,
            mock_context={"mode": "rubric", "task": task},
        )
        trial_verdicts.append(verdict)

    avg_score = round(
        sum(float(v.get("overall_score_100", 0.0)) for v in trial_verdicts) / len(trial_verdicts),
        2,
    )
    restraint_veto = any(bool(v.get("restraint_veto", False)) for v in trial_verdicts)
    sig_preserved = all(bool(v.get("signature_moment_preserved", True)) for v in trial_verdicts)
    if restraint_veto:
        avg_score = min(avg_score, 60.0)

    return {
        "taskID": task["taskID"],
        "rubric": rubric_name,
        "trials": len(trial_verdicts),
        "score": avg_score,
        "restraintVeto": restraint_veto,
        "signatureMomentPreserved": sig_preserved,
        "verdicts": trial_verdicts,
    }


def grade_pairwise_ab(
    candidate_task: Dict[str, Any],
    baseline_task: Dict[str, Any],
    backend: str,
    trials: int,
    config: Dict[str, Any],
) -> Dict[str, Any]:
    rubric_text = (common.RUBRICS_DIR / "pairwise-ab.md").read_text(encoding="utf-8")
    wins, losses, ties = 0, 0, 0
    verdicts: List[Dict[str, Any]] = []

    for trial_idx in range(max(1, trials)):
        # Deterministic position randomization per (taskID, trial) to cancel position bias
        digest = hashlib.sha256(f"{candidate_task['taskID']}:{trial_idx}".encode("utf-8")).digest()
        swapped = (digest[0] % 2) == 1

        opt_a = baseline_task if swapped else candidate_task
        opt_b = candidate_task if swapped else baseline_task

        prompt = (
            f"{rubric_text}\n\n"
            f"## Option A\nDiff:\n```diff\n{opt_a.get('diff', '')[:5000]}\n```\nOutput:\n{opt_a.get('agentOutput', '')[:3000]}\n\n"
            f"## Option B\nDiff:\n```diff\n{opt_b.get('diff', '')[:5000]}\n```\nOutput:\n{opt_b.get('agentOutput', '')[:3000]}\n"
        )
        verdict = invoke_judge_backend(
            backend=backend,
            prompt=prompt,
            config=config,
            mock_context={
                "mode": "pairwise",
                "candidateScore": candidate_task.get("tier2Score", 50.0),
                "baselineScore": baseline_task.get("tier2Score", 50.0),
                "swapped": swapped,
            },
        )
        raw_winner = str(verdict.get("winner", "tie")).upper()
        if raw_winner == "A":
            mapped = "baseline" if swapped else "candidate"
        elif raw_winner == "B":
            mapped = "candidate" if swapped else "baseline"
        else:
            mapped = "tie"

        if mapped == "candidate":
            wins += 1
        elif mapped == "baseline":
            losses += 1
        else:
            ties += 1
        verdicts.append({"trial": trial_idx, "swapped": swapped, "mappedWinner": mapped, "raw": verdict})

    total = max(1, wins + losses + ties)
    win_rate = round((wins + 0.5 * ties) / total, 4)
    return {
        "taskID": candidate_task["taskID"],
        "wins": wins,
        "losses": losses,
        "ties": ties,
        "winRate": win_rate,
        "verdicts": verdicts,
    }


def run_tier3(
    tier2_result: Dict[str, Any],
    backend: str = "mock",
    trials: int = 2,
    baseline_tier2: Optional[Dict[str, Any]] = None,
    tier4_by_task: Optional[Dict[str, Dict[str, Any]]] = None,
    config: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    cfg = config or common.load_config()
    tasks = tier2_result.get("tasks", [])
    baseline_map = {t["taskID"]: t for t in (baseline_tier2 or {}).get("tasks", [])}

    rubric_results: List[Dict[str, Any]] = []
    pairwise_results: List[Dict[str, Any]] = []

    for task in tasks:
        sim_rep = (tier4_by_task or {}).get(task["taskID"])
        rubric_results.append(grade_task_rubric(task, backend, trials, cfg, sim_report=sim_rep))
        if task["taskID"] in baseline_map:
            pairwise_results.append(
                grade_pairwise_ab(task, baseline_map[task["taskID"]], backend, trials, cfg)
            )

    rubric_avg = (
        round(sum(r["score"] for r in rubric_results) / len(rubric_results), 2)
        if rubric_results
        else 100.0
    )
    if pairwise_results:
        pairwise_avg = round(
            (sum(p["winRate"] for p in pairwise_results) / len(pairwise_results)) * 100.0,
            2,
        )
        tier3_score = round(0.70 * rubric_avg + 0.30 * pairwise_avg, 2)
    else:
        pairwise_avg = None
        tier3_score = rubric_avg

    restraint_veto = any(r["restraintVeto"] for r in rubric_results)
    sig_ok = all(r["signatureMomentPreserved"] for r in rubric_results)
    guardrails = [
        {
            "id": "GR-T3-RESTRAINT",
            "name": "LLM Judge Restraint Gate",
            "passed": not restraint_veto,
            "detail": "Passed Restraint pillar" if not restraint_veto else "Judge flagged Restraint veto (invented chrome)",
        },
        {
            "id": "GR-T3-SIGNATURE",
            "name": "LLM Judge Signature Moment Protection",
            "passed": sig_ok,
            "detail": "Signature Moments protected" if sig_ok else "Judge flagged missing/flattened Signature Moment",
        },
    ]

    return {
        "tier": 3,
        "backend": backend,
        "trials": trials,
        "score": tier3_score,
        "rubricAverage": rubric_avg,
        "pairwiseWinRateScore": pairwise_avg,
        "guardrails": guardrails,
        "allGuardrailsPassed": all(g["passed"] for g in guardrails),
        "rubricResults": rubric_results,
        "pairwiseResults": pairwise_results,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Lickable Tier 3 LLM-as-a-Judge evaluation.")
    parser.add_argument("--tier2-json", required=True, help="Path to Tier 2 JSON output.")
    parser.add_argument("--backend", default="mock")
    parser.add_argument("--trials", type=int, default=2)
    args = parser.parse_args()

    t2 = json.loads(Path(args.tier2_json).read_text(encoding="utf-8"))
    res = run_tier3(t2, backend=args.backend, trials=args.trials)
    print(json.dumps(res, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
