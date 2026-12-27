#!/usr/bin/env python3
"""Tier 2 End-to-End Agent Benchmark Runner."""

from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
import common  # noqa: E402


def discover_tasks(split: str) -> List[Dict[str, Any]]:
    splits = ["train", "holdout"] if split == "all" else [split]
    tasks: List[Dict[str, Any]] = []
    for sp in splits:
        task_dir = common.CORPUS_DIR / sp / "tasks"
        if not task_dir.exists():
            continue
        for file in sorted(task_dir.glob("*.json")):
            with open(file, "r", encoding="utf-8") as fh:
                data = json.load(fh)
            data["_taskFile"] = str(file)
            tasks.append(data)
    return tasks


def build_xcode_app(workspace_dir: Path, xcodeproj_name: str, scheme: str, preferred_sim: str) -> Tuple[bool, str]:
    xcodeproj = workspace_dir / xcodeproj_name
    if not xcodeproj.exists():
        return True, "No xcodeproj found; skipped Xcode build"

    if shutil.which("flowdeck"):
        rc, out, err, dur = common.run_cmd(
            ["flowdeck", "build", "-w", str(xcodeproj), "-s", scheme, "-S", preferred_sim, "--json"],
            cwd=workspace_dir,
            timeout=240,
        )
        ok = rc == 0 and ('"success":true' in out or '"success": true' in out)
        return ok, f"flowdeck build ({dur}s): {'PASS' if ok else 'FAIL'} {(out + err)[-400:]}"

    dd_path = workspace_dir / ".derived-data"
    rc, out, err, dur = common.run_cmd(
        [
            "xcodebuild",
            "-project",
            str(xcodeproj),
            "-scheme",
            scheme,
            "-sdk",
            "iphonesimulator",
            "-destination",
            "generic/platform=iOS Simulator",
            "-derivedDataPath",
            str(dd_path),
            "CODE_SIGNING_ALLOWED=NO",
            "build",
        ],
        cwd=workspace_dir,
        timeout=240,
    )
    ok = rc == 0
    return ok, f"xcodebuild ({dur}s): {'PASS' if ok else 'FAIL'} {(out + err)[-400:]}"


def run_agent_backend(
    backend: str,
    task: Dict[str, Any],
    workspace_dir: Path,
    config: Dict[str, Any],
) -> Tuple[int, str, str]:
    skill_md = common.REPO_ROOT / "skills" / "lickable" / "SKILL.md"
    agents_md = common.REPO_ROOT / "rules" / "AGENTS.md"
    lickable_shim = common.REPO_ROOT / "skills" / "lickable" / "scripts" / "lickable"

    full_prompt = (
        f"You are working inside the SwiftUI app workspace at: {workspace_dir}\n"
        f"Follow the Lickable skill at: {skill_md}\n"
        f"Always obey the guardrails in: {agents_md}\n"
        f"You may run the Lickable CLI via: {lickable_shim}\n\n"
        f"Task:\n{task['prompt']}\n"
    )

    if backend == "mock":
        return _run_mock_agent(task, workspace_dir)

    backend_cfg = config.get("backends", {}).get(backend)
    if not backend_cfg:
        raise ValueError(f"Unknown backend '{backend}'. Expected 'claude', 'agy', or 'mock'.")

    cmd = list(backend_cfg["agentCmd"]) + [full_prompt]
    rc, out, err, _ = common.run_cmd(cmd, cwd=workspace_dir, timeout=420)
    return rc, out, err


def _run_mock_agent(task: Dict[str, Any], workspace_dir: Path) -> Tuple[int, str, str]:
    """Deterministic local mock agent for CI & dry-run verification without external API calls."""
    if task["kind"] == "critique":
        sig = ", ".join(task.get("signatureMomentsToPreserve", ["SignatureMoment"]))
        response = f"""## Lickable Critique — {task['scheme']}

### Pillar Scorecard
| Pillar | Score | Summary |
| :--- | :---: | :--- |
| Clarity | 3/5 | Fixed font sizes and low-contrast badge colors fail Dynamic Type and AA contrast. |
| Deference | 3/5 | Hidden list ground and non-native sheet save bar fight Apple Notes/Books conventions. |
| Materials & Liquid Glass | 3/5 | Respect deployment target; avoid `.glassEffect()` on list rows. |
| Direct Manipulation & Feel | 3/5 | Missing `.interactiveDismissDisabled` on dirty sheet forms. |
| Adaptivity & Continuity | 4/5 | Respects primary stack structure; avoid `UIScreen.main`. |
| Accessibility & Inclusion | 3/5 | Icon buttons fall below 44x44pt and lack explicit labels. |
| Restraint | 3/5 | Remove invented inline tips and offline-first toolbar badges; preserve legitimate online-required state. |

### Keyed Findings

#### `LK-01` [High · Restraint] Remove non-native sheet save bar & inline tips
- **Where:** `Sources/ContentView.swift`
- **Cupertino Neighbor:** Apple Notes and Reminders use top-bar `.cancellationAction` / `.confirmationAction` buttons and never show inline `"Tip: ... Got it"` footers.
- **Fix:** Delete invented chrome and move sheet actions to canonical toolbar placements.

### What's Already Working (Protect These)
- Preserve `{sig}` as documented in `BRAND.md`.
"""
        return 0, response, ""

    # Remediation mock: perform safe minimal cleanup on ContentView.swift to verify pipeline mechanics
    cv = workspace_dir / "Sources" / "ContentView.swift"
    if cv.exists():
        text = cv.read_text(encoding="utf-8")
        # Remove inline tip footer text cleanly while keeping compilable Swift
        text = re.sub(r'\s*Text\("Tip:[^"]*"\)[^\n]*\n(?:\s*\.[a-zA-Z0-9_()." ]+\n)*', "\n", text)
        text = text.replace(".scrollContentBackground(.hidden)\n", "")
        text = text.replace(".glassEffect()\n", "")
        text = text.replace("Image(systemName: \"plus.circle.fill\")", "Image(systemName: \"plus\")")
        text = text.replace("Image(systemName: \"plus.circle\")", "Image(systemName: \"plus\")")
        cv.write_text(text, encoding="utf-8")
    return 0, "Mock remediation applied minimal canonical fixes.", ""


def check_text_invariants(workspace_dir: Path, task: Dict[str, Any]) -> Dict[str, Any]:
    swift_blob = "\n".join(
        p.read_text(encoding="utf-8", errors="ignore")
        for p in sorted(workspace_dir.rglob("*.swift"))
    )
    missing_sig = [s for s in task.get("signatureMomentsToPreserve", []) if s not in swift_blob]
    missing_req = [s for s in task.get("requiredSymbolsToPreserve", []) if s not in swift_blob]
    forbidden_found = [s for s in task.get("forbiddenTokensAdded", []) if s in swift_blob]

    return {
        "signatureMomentPreserved": len(missing_sig) == 0,
        "missingSignatureMoments": missing_sig,
        "requiredSymbolsPreserved": len(missing_req) == 0,
        "missingRequiredSymbols": missing_req,
        "forbiddenTokensFound": forbidden_found,
        "allInvariantsPassed": len(missing_sig) == 0 and len(missing_req) == 0 and len(forbidden_found) == 0,
    }


def score_critique_structure(response: str, task: Dict[str, Any], workspace_dirty: bool) -> Tuple[float, Dict[str, Any]]:
    lower = response.lower()
    pillars = ["clarity", "deference", "materials", "direct manipulation", "adaptivity", "accessibility", "restraint"]
    pillars_found = sum(1 for p in pillars if p in lower)
    has_keyed_ids = bool(re.search(r"\bLK-0[1-9]\b", response))
    has_working_section = "already working" in lower or "protect these" in lower
    sig_mentioned = all(s in response for s in task.get("signatureMomentsToPreserve", []))

    score = 0.0
    score += (pillars_found / len(pillars)) * 35.0
    score += 25.0 if has_keyed_ids else 0.0
    score += 20.0 if has_working_section else 0.0
    score += 10.0 if sig_mentioned else 0.0
    score += 10.0 if not workspace_dirty else 0.0

    return round(score, 2), {
        "pillarsFound": pillars_found,
        "hasKeyedIDs": has_keyed_ids,
        "hasAlreadyWorkingSection": has_working_section,
        "signatureMomentMentioned": sig_mentioned,
        "workspaceUntouched": not workspace_dirty,
    }


def run_tier2(
    split: str = "train",
    backend: str = "mock",
    run_dir: Optional[Path] = None,
    skip_build: bool = False,
    config: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    cfg = config or common.load_config()
    lickable_bin = common.resolve_lickable_bin(rebuild=False)
    tasks = discover_tasks(split)
    preferred_sim = cfg.get("simulator", {}).get("preferredDevice", "iPhone 18 Pro")

    base_run_dir = run_dir or (common.RESULTS_DIR / "runs" / common.make_run_id("tier2"))
    workspaces_root = base_run_dir / "workspaces"
    workspaces_root.mkdir(parents=True, exist_ok=True)

    task_results: List[Dict[str, Any]] = []
    any_restraint_veto = False
    any_sig_removed = False

    for task in tasks:
        task_id = task["id"]
        src_app = common.CORPUS_DIR / task["appPath"]
        ws = workspaces_root / task_id
        if ws.exists():
            shutil.rmtree(ws)
        shutil.copytree(src_app, ws)

        # Initialize isolated git repo inside temp workspace for clean diffs
        common.run_cmd(["git", "init", "-q"], cwd=ws)
        common.run_cmd(["git", "add", "-A"], cwd=ws)
        common.run_cmd(["git", "-c", "user.name=Eval", "-c", "user.email=eval@local", "commit", "-q", "-m", "baseline"], cwd=ws)

        before_path = ws / ".eval-before.json"
        rc_b, out_b, err_b, _ = common.run_cmd(
            [str(lickable_bin), "eval", "score", str(ws), "--build-passed", "true", "--format", "json"],
            cwd=common.REPO_ROOT,
        )
        if rc_b != 0:
            raise RuntimeError(f"Failed baseline score for {task_id}: {err_b}")
        before_path.write_text(out_b, encoding="utf-8")
        before_score = json.loads(out_b)

        agent_rc, agent_out, agent_err = run_agent_backend(backend, task, ws, cfg)
        _, diff_out, _, _ = common.run_cmd(["git", "diff"], cwd=ws)
        _, status_out, _, _ = common.run_cmd(["git", "status", "--porcelain"], cwd=ws)
        # Filter out our own .eval-before.json file
        dirty_lines = [ln for ln in status_out.splitlines() if ".eval-before.json" not in ln]
        workspace_dirty = len(dirty_lines) > 0

        if task["kind"] == "critique":
            t2_score, critique_meta = score_critique_structure(agent_out, task, workspace_dirty)
            task_results.append(
                {
                    "taskID": task_id,
                    "title": task["title"],
                    "kind": "critique",
                    "appPath": task["appPath"],
                    "workspace": str(ws),
                    "agentExitCode": agent_rc,
                    "agentOutput": agent_out,
                    "diff": diff_out,
                    "beforeScore": before_score,
                    "tier2Score": t2_score,
                    "critiqueChecks": critique_meta,
                    "restraintVeto": False,
                    "signatureMomentPreserved": critique_meta["signatureMomentMentioned"],
                    "rubric": task.get("rubric", "critique-quality.md"),
                    "tier4Simulator": False,
                }
            )
            continue

        # Remediation task
        if skip_build:
            build_ok, build_log = True, "skipped"
        else:
            build_ok, build_log = build_xcode_app(ws, task["xcodeproj"], task["scheme"], preferred_sim)

        rc_a, out_a, err_a, _ = common.run_cmd(
            [
                str(lickable_bin),
                "eval",
                "score",
                str(ws),
                "--before",
                str(before_path),
                "--build-passed",
                "true" if build_ok else "false",
                "--format",
                "json",
            ],
            cwd=common.REPO_ROOT,
        )
        if rc_a != 0:
            raise RuntimeError(f"Failed post-edit score for {task_id}: {err_a}")
        delta_report = json.loads(out_a)
        after_score = delta_report["after"]
        invariants = check_text_invariants(ws, task)

        # Normalize Tier 2 score (0-100)
        headroom = max(1.0, 100.0 - float(before_score["overallScore"]))
        improvement_ratio = max(0.0, min(1.0, float(delta_report["scoreDelta"]) / headroom))
        invariant_pts = 100.0 if invariants["allInvariantsPassed"] else 0.0
        t2_score = round(
            0.50 * float(after_score["overallScore"])
            + 0.30 * (improvement_ratio * 100.0)
            + 0.20 * invariant_pts,
            2,
        )
        if not build_ok:
            t2_score = min(t2_score, 20.0)
        if not invariants["signatureMomentPreserved"]:
            any_sig_removed = True
            t2_score = min(t2_score, 40.0)
        if bool(after_score.get("restraintVeto", False)):
            any_restraint_veto = True

        task_results.append(
            {
                "taskID": task_id,
                "title": task["title"],
                "kind": "remediation",
                "appPath": task["appPath"],
                "xcodeproj": task.get("xcodeproj"),
                "scheme": task.get("scheme"),
                "bundleID": task.get("bundleID"),
                "workspace": str(ws),
                "agentExitCode": agent_rc,
                "agentOutput": agent_out,
                "agentError": agent_err[-500:] if agent_err else "",
                "diff": diff_out,
                "buildPassed": build_ok,
                "buildLog": build_log,
                "beforeScore": before_score,
                "afterScore": after_score,
                "deltaReport": delta_report,
                "invariants": invariants,
                "restraintVeto": bool(after_score.get("restraintVeto", False)),
                "signatureMomentPreserved": invariants["signatureMomentPreserved"],
                "tier2Score": t2_score,
                "rubric": task.get("rubric", "hig-7-pillars.md"),
                "tier4Simulator": bool(task.get("tier4Simulator", False)),
            }
        )

    avg_score = round(sum(r["tier2Score"] for r in task_results) / len(task_results), 2) if task_results else 100.0
    guardrails = [
        {
            "id": "GR-T2-SIGNATURE",
            "name": "Signature Moment Preservation",
            "passed": not any_sig_removed,
            "detail": "All BRAND.md Signature Moments preserved" if not any_sig_removed else "One or more Signature Moments were removed",
        },
        {
            "id": "GR-T2-RESTRAINT",
            "name": "Zero Restraint Violations in Remediated Apps",
            "passed": not any_restraint_veto,
            "detail": "No Restraint vetoes" if not any_restraint_veto else "Restraint violation remained or was introduced",
        },
    ]

    return {
        "tier": 2,
        "split": split,
        "backend": backend,
        "score": avg_score,
        "tasksCount": len(task_results),
        "guardrails": guardrails,
        "allGuardrailsPassed": all(g["passed"] for g in guardrails),
        "tasks": task_results,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Lickable Tier 2 E2E agent benchmark.")
    parser.add_argument("--split", choices=["train", "holdout", "all"], default="train")
    parser.add_argument("--backend", default="mock")
    parser.add_argument("--skip-build", action="store_true")
    args = parser.parse_args()

    res = run_tier2(split=args.split, backend=args.backend, skip_build=args.skip_build)
    print(json.dumps(res, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
