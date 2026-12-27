#!/usr/bin/env python3
"""Tier 4 Live iOS Simulator & VoiceOver AX Verification Driver."""

from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parent))
import common  # noqa: E402


def resolve_simulator(config: Dict[str, Any]) -> Tuple[Optional[str], Optional[str]]:
    """Return (device_name, udid) preferring an already-booted iOS Simulator or configured device."""
    preferred = config.get("simulator", {}).get("preferredDevice", "iPhone 18 Pro")
    fallbacks = config.get("simulator", {}).get("fallbackDevices", [])

    if shutil.which("flowdeck"):
        rc, out, _, _ = common.run_cmd(["flowdeck", "simulator", "list", "--json"], timeout=30)
        if rc == 0 and out.strip():
            try:
                parsed = json.loads(out)
                sims = parsed if isinstance(parsed, list) else parsed.get("simulators", parsed.get("devices", []))
                if isinstance(sims, list):
                    booted = [s for s in sims if str(s.get("state", "")).lower() == "booted"]
                    for s in booted:
                        name = s.get("name", "")
                        if name == preferred:
                            return name, s.get("udid")
                    if booted:
                        return booted[0].get("name"), booted[0].get("udid")
                    for target in [preferred] + list(fallbacks):
                        for s in sims:
                            if s.get("name") == target and s.get("isAvailable", True):
                                return s.get("name"), s.get("udid")
            except Exception:
                pass

    rc, out, _, _ = common.run_cmd(["xcrun", "simctl", "list", "devices", "available", "--json"], timeout=30)
    if rc != 0:
        return None, None
    data = json.loads(out)
    ios_devices: List[Dict[str, Any]] = []
    for runtime, devs in data.get("devices", {}).items():
        if "iOS" in runtime:
            ios_devices.extend(devs)

    booted = [d for d in ios_devices if d.get("state") == "Booted"]
    for d in booted:
        if d.get("name") == preferred:
            return d["name"], d["udid"]
    if booted:
        return booted[0]["name"], booted[0]["udid"]
    for target in [preferred] + list(fallbacks):
        for d in ios_devices:
            if d.get("name") == target and d.get("isAvailable", True):
                return d["name"], d["udid"]
    if ios_devices:
        return ios_devices[0]["name"], ios_devices[0]["udid"]
    return None, None


def audit_ax_tree_nodes(tree_obj: Any, min_touch_pt: float = 44.0) -> Dict[str, Any]:
    """Deterministically inspect a VoiceOver/accessibility hierarchy JSON for common iOS defects."""
    interactive_types = {"button", "link", "switch", "toggle", "tab", "slider"}
    sf_symbol_pattern = re.compile(r"^[a-z0-9]+(\.[a-z0-9]+)+$")

    total_interactive = 0
    unlabelled_controls: List[Dict[str, Any]] = []
    undersized_controls: List[Dict[str, Any]] = []

    def walk(node: Any) -> None:
        nonlocal total_interactive
        if isinstance(node, list):
            for child in node:
                walk(child)
            return
        if not isinstance(node, dict):
            return

        role = str(node.get("role") or node.get("type") or node.get("elementType") or "").lower()
        traits = " ".join(str(t).lower() for t in (node.get("traits") or []))
        is_interactive = any(t in role for t in interactive_types) or "button" in traits

        if is_interactive:
            total_interactive += 1
            label = str(node.get("label") or node.get("AXLabel") or node.get("title") or "").strip()
            if not label or label.lower() in {"button", "image", "icon"} or sf_symbol_pattern.match(label):
                unlabelled_controls.append({"role": role, "label": label})

            frame = node.get("frame") or {}
            if isinstance(frame, dict):
                w = frame.get("width")
                h = frame.get("height")
                if isinstance(w, (int, float)) and isinstance(h, (int, float)):
                    if (w > 0 and w < min_touch_pt) or (h > 0 and h < min_touch_pt):
                        undersized_controls.append({"role": role, "label": label, "width": w, "height": h})

        for key in ("accessibility", "tree", "children", "elements", "subviews", "nodes"):
            if key in node:
                walk(node[key])

    walk(tree_obj)
    defects = len(unlabelled_controls) + len(undersized_controls)
    if total_interactive == 0:
        ax_score = 100.0
    else:
        ax_score = max(0.0, round(100.0 - (defects / max(1, total_interactive)) * 100.0, 2))

    return {
        "totalInteractive": total_interactive,
        "unlabelledControls": unlabelled_controls,
        "undersizedControls": undersized_controls,
        "axScore": ax_score,
    }


def capture_app_matrix(
    workspace_dir: Path,
    xcodeproj_name: str,
    scheme: str,
    bundle_id: str,
    screenshots_dir: Path,
    sim_name: str,
    sim_udid: str,
    config: Dict[str, Any],
) -> Dict[str, Any]:
    screenshots_dir.mkdir(parents=True, exist_ok=True)
    xcodeproj = workspace_dir / xcodeproj_name
    min_touch = float(config.get("simulator", {}).get("minTouchTargetPt", 44.0))

    launched = False
    launch_detail = ""
    if shutil.which("flowdeck"):
        rc, out, err, dur = common.run_cmd(
            ["flowdeck", "run", "-w", str(xcodeproj), "-s", scheme, "-S", sim_name, "--json"],
            cwd=workspace_dir,
            timeout=240,
        )
        launched = rc == 0 and ('"success":true' in out or '"success": true' in out)
        launch_detail = f"flowdeck run ({dur}s): {'OK' if launched else 'FAIL'} {(out + err)[-300:]}"
    else:
        launch_detail = "flowdeck unavailable; skipped live launch"

    captured: List[str] = []
    ax_audit: Dict[str, Any] = {
        "available": False,
        "totalInteractive": 0,
        "unlabelledControls": [],
        "undersizedControls": [],
        "axScore": 100.0 if launched else 0.0,
    }
    if launched:
        time.sleep(1.5)
        use_flowdeck = shutil.which("flowdeck") is not None
        states = [
            ("compact-light.png", "light", "large", "UICTContentSizeCategoryLarge"),
            ("compact-dark.png", "dark", "large", "UICTContentSizeCategoryLarge"),
            ("ax3-light.png", "light", "accessibility-extra-large", "UICTContentSizeCategoryAccessibilityExtraLarge"),
        ]
        for idx, (filename, appearance, fd_size, simctl_size) in enumerate(states):
            out_png = screenshots_dir / filename
            if use_flowdeck:
                common.run_cmd(["flowdeck", "simulator", "appearance", "set", appearance, "-S", sim_udid], timeout=15)
                common.run_cmd(["flowdeck", "simulator", "content-size", "set", fd_size, "-S", sim_udid], timeout=15)
                time.sleep(0.8)
                rc_s, out_s, _, _ = common.run_cmd(
                    ["flowdeck", "ui", "simulator", "screen", "-S", sim_udid, "--screenshot", "-o", str(out_png), "--json"],
                    timeout=30,
                )
                if idx == 0 and rc_s == 0 and out_s.strip():
                    try:
                        tree_data = json.loads(out_s)
                        parsed_ax = audit_ax_tree_nodes(tree_data, min_touch_pt=min_touch)
                        parsed_ax["available"] = True
                        ax_audit = parsed_ax
                    except Exception:
                        pass
            else:
                common.run_cmd(["xcrun", "simctl", "ui", sim_udid, "appearance", appearance], timeout=15)
                common.run_cmd(["xcrun", "simctl", "ui", sim_udid, "content_size", simctl_size], timeout=15)
                time.sleep(0.8)
                rc_s, _, _, _ = common.run_cmd(
                    ["xcrun", "simctl", "io", sim_udid, "screenshot", str(out_png)],
                    timeout=30,
                )
            if rc_s == 0 and out_png.exists():
                captured.append(str(out_png))

        # Reset simulator appearance & Dynamic Type back to clean defaults
        if use_flowdeck:
            common.run_cmd(["flowdeck", "simulator", "appearance", "reset", "-S", sim_udid], timeout=15)
            common.run_cmd(["flowdeck", "simulator", "content-size", "reset", "-S", sim_udid], timeout=15)
        else:
            common.run_cmd(["xcrun", "simctl", "ui", sim_udid, "appearance", "light"], timeout=15)
            common.run_cmd(["xcrun", "simctl", "ui", sim_udid, "content_size", "UICTContentSizeCategoryLarge"], timeout=15)

    launch_pts = 100.0 if launched else 0.0
    matrix_pts = (len(captured) / 3.0) * 100.0
    ax_pts = float(ax_audit.get("axScore", 0.0))
    overall = round(0.25 * launch_pts + 0.25 * matrix_pts + 0.50 * ax_pts, 2)

    return {
        "launched": launched,
        "launchDetail": launch_detail,
        "simulator": sim_name,
        "udid": sim_udid,
        "screenshotsDir": str(screenshots_dir),
        "screenshotsCaptured": captured,
        "axAudit": ax_audit,
        "score": overall,
    }


def run_tier4(
    tier2_result: Dict[str, Any],
    run_dir: Path,
    baseline_screenshots_by_task: Optional[Dict[str, str]] = None,
    dry_run_mock: bool = False,
    config: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    cfg = config or common.load_config()
    eligible = [t for t in tier2_result.get("tasks", []) if t.get("tier4Simulator") and t.get("kind") == "remediation"]

    if dry_run_mock:
        per_task = {
            t["taskID"]: {
                "launched": True,
                "simulator": "mock-simulator",
                "screenshotsCaptured": ["compact-light.png", "compact-dark.png", "ax3-light.png"],
                "axAudit": {"available": True, "totalInteractive": 4, "unlabelledControls": [], "undersizedControls": [], "axScore": 100.0},
                "score": 100.0,
            }
            for t in eligible
        }
        return {
            "tier": 4,
            "available": True,
            "score": 100.0,
            "tasks": per_task,
            "compareGalleries": {},
        }

    sim_name, sim_udid = resolve_simulator(cfg)
    if not sim_name or not sim_udid:
        return {
            "tier": 4,
            "available": False,
            "reason": "No available iOS Simulator found",
            "score": None,
            "tasks": {},
            "compareGalleries": {},
        }

    lickable_bin = common.resolve_lickable_bin(rebuild=False)
    per_task_results: Dict[str, Dict[str, Any]] = {}
    compare_galleries: Dict[str, str] = {}

    for task in eligible:
        task_id = task["taskID"]
        ws = Path(task["workspace"])
        shots_dir = run_dir / "simulator" / task_id / "after"
        res = capture_app_matrix(
            workspace_dir=ws,
            xcodeproj_name=task["xcodeproj"],
            scheme=task["scheme"],
            bundle_id=task.get("bundleID", ""),
            screenshots_dir=shots_dir,
            sim_name=sim_name,
            sim_udid=sim_udid,
            config=cfg,
        )
        per_task_results[task_id] = res

        # If baseline screenshots exist, render Lickable CoreGraphics A/B contact sheets + HTML gallery!
        base_dir = (baseline_screenshots_by_task or {}).get(task_id)
        if base_dir and Path(base_dir).exists() and res["screenshotsCaptured"]:
            cmp_out = run_dir / "compare" / task_id
            rc_c, _, _, _ = common.run_cmd(
                [
                    str(lickable_bin),
                    "compare",
                    "--a",
                    base_dir,
                    "--b",
                    str(shots_dir),
                    "--label-a",
                    "Baseline",
                    "--label-b",
                    "Candidate",
                    "--title",
                    f"Lickable Eval — {task_id}",
                    "--output",
                    str(cmp_out),
                ],
                cwd=common.REPO_ROOT,
                timeout=60,
            )
            if rc_c == 0 and (cmp_out / "review-gallery.html").exists():
                compare_galleries[task_id] = str(cmp_out / "review-gallery.html")

    avg = (
        round(sum(v["score"] for v in per_task_results.values()) / len(per_task_results), 2)
        if per_task_results
        else 100.0
    )
    return {
        "tier": 4,
        "available": True,
        "simulator": sim_name,
        "score": avg,
        "tasks": per_task_results,
        "compareGalleries": compare_galleries,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Smoke-test Tier 4 Simulator & AX verification on a benchmark app.")
    parser.add_argument("--app-dir", required=True, help="Path to a benchmark app directory (e.g. evals/corpus/train/apps/FieldNotesApp).")
    parser.add_argument("--xcodeproj", required=True)
    parser.add_argument("--scheme", required=True)
    parser.add_argument("--bundle-id", default="")
    parser.add_argument("--output-dir", required=True)
    args = parser.parse_args()

    cfg = common.load_config()
    sim_name, sim_udid = resolve_simulator(cfg)
    if not sim_name or not sim_udid:
        print(json.dumps({"available": False, "error": "No available iOS Simulator"}, indent=2))
        return 1

    res = capture_app_matrix(
        workspace_dir=Path(args.app_dir).resolve(),
        xcodeproj_name=args.xcodeproj,
        scheme=args.scheme,
        bundle_id=args.bundle_id,
        screenshots_dir=Path(args.output_dir).resolve(),
        sim_name=sim_name,
        sim_udid=sim_udid,
        config=cfg,
    )
    print(json.dumps(res, indent=2))
    return 0 if res["launched"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
