#!/usr/bin/env python3
"""Unified 4-Tier Lickable Evaluation Entrypoint (`fast`, `standard`, `full`)."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional

sys.path.insert(0, str(Path(__file__).resolve().parent))
import common  # noqa: E402
import judge  # noqa: E402
import run_agent_eval  # noqa: E402
import run_tier1  # noqa: E402
import sim_verify  # noqa: E402


def render_diagnostics_markdown(report: Dict[str, Any]) -> str:
    lines: List[str] = [
        f"# Lickable Evaluation Diagnostics (`{report['profile']}` · `{report['split']}`)",
        "",
        f"- **Composite Score:** **{report['compositeScore']:.2f} / 100**",
        f"- **Guardrails:** {'PASS' if report['allGuardrailsPassed'] else '**FAIL**'}",
        f"- **Tier Scores:** T1={report['tierScores'].get('tier1')} · T2={report['tierScores'].get('tier2')} · T3={report['tierScores'].get('tier3')} · T4={report['tierScores'].get('tier4')}",
        "",
        "## Guardrails",
    ]
    for g in report.get("guardrails", []):
        mark = "x" if g.get("passed") else " "
        lines.append(f"- [{mark}] **{g.get('name')}** (`{g.get('id')}`): {g.get('detail')}")

    lines.append("")
    lines.append("## Actionable Failure Diagnostics")
    diags = report.get("diagnostics", [])
    if not diags:
        lines.append("No failure diagnostics reported.")
    else:
        for i, d in enumerate(diags[:20], start=1):
            lines.append(f"{i}. **[{d.get('category')}]** `{d.get('target')}` — {d.get('summary')} _Focus: {d.get('suggestedFocus')}_")
    return "\n".join(lines) + "\n"


def run_evaluation(
    profile: str = "fast",
    split: str = "train",
    backend: str = "mock",
    trials: Optional[int] = None,
    rebuild_cli: bool = False,
    skip_swift_tests: bool = False,
    skip_xcode_build: bool = False,
    baseline_run_dir: Optional[Path] = None,
    output_dir: Optional[Path] = None,
    config: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    cfg = config or common.load_config()
    if profile not in cfg["profiles"]:
        raise ValueError(f"Unknown profile '{profile}'. Choose from: {list(cfg['profiles'].keys())}")

    profile_cfg = cfg["profiles"][profile]
    tiers_enabled: List[int] = profile_cfg["tiers"]
    effective_trials = trials if trials is not None else int(profile_cfg.get("trials", 1))

    run_id = common.make_run_id(f"eval-{profile}-{split}")
    run_dir = output_dir or (common.RESULTS_DIR / "runs" / run_id)
    run_dir.mkdir(parents=True, exist_ok=True)

    baseline_tier2 = None
    baseline_shots = None
    if baseline_run_dir and (baseline_run_dir / "report.json").exists():
        base_rep = json.loads((baseline_run_dir / "report.json").read_text(encoding="utf-8"))
        baseline_tier2 = base_rep.get("tiers", {}).get("tier2")
        t4_base = base_rep.get("tiers", {}).get("tier4", {})
        if isinstance(t4_base, dict) and isinstance(t4_base.get("tasks"), dict):
            baseline_shots = {
                tid: data.get("screenshotsDir")
                for tid, data in t4_base["tasks"].items()
                if data.get("screenshotsDir")
            }

    tier_outputs: Dict[str, Any] = {}
    tier_scores: Dict[str, Optional[float]] = {"tier1": None, "tier2": None, "tier3": None, "tier4": None}
    all_guardrails: List[Dict[str, Any]] = []
    all_diagnostics: List[Dict[str, Any]] = []

    # Tier 1: Deterministic CLI (AST F1, FPR, Contrast, Skill Hygiene)
    if 1 in tiers_enabled:
        t1 = run_tier1.run_tier1(
            split=split,
            rebuild=rebuild_cli,
            run_swift_tests=not skip_swift_tests,
            config=cfg,
        )
        tier_outputs["tier1"] = t1
        tier_scores["tier1"] = t1["score"]
        all_guardrails.extend(t1.get("guardrails", []))
        all_diagnostics.extend(t1.get("diagnostics", []))

    # Tier 2: End-to-End Agent Benchmark Runs
    t2 = None
    if 2 in tiers_enabled:
        t2 = run_agent_eval.run_tier2(
            split=split,
            backend=backend,
            run_dir=run_dir,
            skip_build=skip_xcode_build,
            config=cfg,
        )
        tier_outputs["tier2"] = t2
        tier_scores["tier2"] = t2["score"]
        all_guardrails.extend(t2.get("guardrails", []))
        for task in t2.get("tasks", []):
            if task.get("tier2Score", 100.0) < 85.0:
                all_diagnostics.append(
                    {
                        "priority": len(all_diagnostics) + 1,
                        "category": "tier2-agent-task",
                        "target": task["taskID"],
                        "summary": f"Agent task `{task['taskID']}` scored {task['tier2Score']}/100 (build={task.get('buildPassed', 'n/a')}, restraintVeto={task.get('restraintVeto')}).",
                        "suggestedFocus": "Refine the relevant Lickable playbook or SKILL.md routing guidance for this workflow.",
                    }
                )

    # Tier 4 runs BEFORE Tier 3 if enabled so screenshots & AX reports feed into multimodal Tier 3 judging!
    t4 = None
    if 4 in tiers_enabled and t2 is not None:
        t4 = sim_verify.run_tier4(
            tier2_result=t2,
            run_dir=run_dir,
            baseline_screenshots_by_task=baseline_shots,
            dry_run_mock=(backend == "mock"),
            config=cfg,
        )
        tier_outputs["tier4"] = t4
        tier_scores["tier4"] = t4.get("score")
        for tid, sim_res in (t4.get("tasks") or {}).items():
            ax = sim_res.get("axAudit") or {}
            if ax.get("unlabelledControls") or ax.get("undersizedControls"):
                all_diagnostics.append(
                    {
                        "priority": len(all_diagnostics) + 1,
                        "category": "tier4-simulator-ax",
                        "target": tid,
                        "summary": f"Live Simulator AX check for `{tid}` found {len(ax.get('unlabelledControls', []))} unlabelled and {len(ax.get('undersizedControls', []))} <44pt controls.",
                        "suggestedFocus": "Strengthen accessibility & hit-target guidance in references/harden.md and references/polish.md.",
                    }
                )

    # Tier 3: LLM-as-a-Judge Rubric & Blind Pairwise A/B
    if 3 in tiers_enabled and t2 is not None:
        t3 = judge.run_tier3(
            tier2_result=t2,
            backend=backend,
            trials=effective_trials,
            baseline_tier2=baseline_tier2,
            tier4_by_task=(t4 or {}).get("tasks"),
            config=cfg,
        )
        tier_outputs["tier3"] = t3
        tier_scores["tier3"] = t3["score"]
        all_guardrails.extend(t3.get("guardrails", []))
        for r in t3.get("rubricResults", []):
            if r.get("score", 100.0) < 85.0:
                all_diagnostics.append(
                    {
                        "priority": len(all_diagnostics) + 1,
                        "category": "tier3-hig-rubric",
                        "target": r["taskID"],
                        "summary": f"Judge rubric `{r['rubric']}` scored `{r['taskID']}` at {r['score']}/100 (restraintVeto={r['restraintVeto']}).",
                        "suggestedFocus": "Inspect judge defects and improve playbook specificity without inflating SKILL.md line count.",
                    }
                )

    composite = common.compute_composite_score(profile, tier_scores, cfg)
    all_ok = all(bool(g.get("passed", False)) for g in all_guardrails)

    report = {
        "schemaVersion": 1,
        "runID": run_id,
        "timestamp": common.utc_now_iso(),
        "commit": common.git_head_short(),
        "profile": profile,
        "split": split,
        "backend": backend,
        "compositeScore": composite,
        "tierScores": tier_scores,
        "guardrails": all_guardrails,
        "allGuardrailsPassed": all_ok,
        "diagnostics": all_diagnostics,
        "tiers": tier_outputs,
        "outputDir": str(run_dir),
    }

    (run_dir / "report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    (run_dir / "diagnostics.md").write_text(render_diagnostics_markdown(report), encoding="utf-8")
    return report


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Lickable 4-tier evaluation suite.")
    parser.add_argument("--profile", choices=["fast", "standard", "full"], default="fast")
    parser.add_argument("--split", choices=["train", "holdout", "all"], default="train")
    parser.add_argument("--backend", default="mock", help="Agent/Judge backend: claude, agy, or mock.")
    parser.add_argument("--trials", type=int, default=None, help="Override judge trial count.")
    parser.add_argument("--rebuild-cli", action="store_true")
    parser.add_argument("--skip-swift-tests", action="store_true")
    parser.add_argument("--skip-xcode-build", action="store_true")
    parser.add_argument("--baseline-run", type=Path, default=None)
    parser.add_argument("--output-dir", type=Path, default=None)
    parser.add_argument("--json", action="store_true", help="Print full JSON report to stdout.")
    args = parser.parse_args()

    report = run_evaluation(
        profile=args.profile,
        split=args.split,
        backend=args.backend,
        trials=args.trials,
        rebuild_cli=args.rebuild_cli,
        skip_swift_tests=args.skip_swift_tests,
        skip_xcode_build=args.skip_xcode_build,
        baseline_run_dir=args.baseline_run,
        output_dir=args.output_dir,
    )

    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print(render_diagnostics_markdown(report))
        print(f"Artifacts written to: {report['outputDir']}")

    return 0 if report["allGuardrailsPassed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
