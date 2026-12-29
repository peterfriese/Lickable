#!/usr/bin/env python3
"""
Reproducible runner for Lickable Showcase A/B arms.

Stages a clean XcodeGen iOS 26+ SwiftUI scaffold in an isolated /tmp workspace
(completely outside the Lickable repository so baseline runs cannot discover
SKILL.md or rules/AGENTS.md), toggles the `lickable` Antigravity plugin via
`agy plugin disable/enable lickable`, invokes `agy` with a pinned model and
`--no-server` (fresh embedded language server), builds with FlowDeck, runs
deterministic Lickable audits, and copies the finished project into
`showcase/<app>/<arm>/`.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

REPO_ROOT = Path(__file__).resolve().parents[2]
SHOWCASE_ROOT = REPO_ROOT / "showcase"
LICKABLE_SHIM = REPO_ROOT / "skills" / "lickable" / "scripts" / "lickable"
DEFAULT_MODEL = "gemini-4-neon-high"
DEFAULT_SIMULATOR = "iPhone 18 Pro"

APP_SPECS: Dict[str, Dict[str, str]] = {
    "roastlog": {
        "name": "RoastLog",
        "bundlePrefix": "dev.lickable.showcase.roastlog",
    },
    "spindle": {
        "name": "Spindle",
        "bundlePrefix": "dev.lickable.showcase.spindle",
    },
    "tripledger": {
        "name": "TripLedger",
        "bundlePrefix": "dev.lickable.showcase.tripledger",
    },
}


def run_cmd(
    cmd: List[str],
    cwd: Optional[Path] = None,
    timeout: int = 900,
    env: Optional[Dict[str, str]] = None,
) -> Tuple[int, str, str, float]:
    t0 = time.monotonic()
    proc = subprocess.run(
        cmd,
        cwd=str(cwd) if cwd else None,
        capture_output=True,
        text=True,
        timeout=timeout,
        env=env,
    )
    elapsed = round(time.monotonic() - t0, 2)
    return proc.returncode, proc.stdout, proc.stderr, elapsed


def parse_prompt_md(app_slug: str) -> Tuple[str, str]:
    prompt_file = SHOWCASE_ROOT / app_slug / "prompt.md"
    raw = prompt_file.read_text(encoding="utf-8")
    parts = re.split(r"^## Lickable Addendum.*$", raw, maxsplit=1, flags=re.MULTILINE)
    base_section = parts[0]
    # Strip the top heading and "## Base Product Prompt..." heading
    base_body = re.sub(r"^# .*?\n+## Base Product Prompt.*?\n+", "", base_section, count=1, flags=re.DOTALL).strip()
    base_body = re.sub(r"\n---\s*$", "", base_body).strip()
    addendum = parts[1].strip() if len(parts) > 1 else ""
    return base_body, addendum


def write_scaffold(workspace: Path, app_slug: str, arm: str) -> Dict[str, str]:
    spec = APP_SPECS[app_slug]
    app_name = spec["name"]
    arm_suffix = "without" if arm == "without-lickable" else "with"
    bundle_id = f"{spec['bundlePrefix']}.{arm_suffix}"
    display_name = f"{app_name} (Base)" if arm == "without-lickable" else app_name

    if workspace.exists():
        shutil.rmtree(workspace)
    (workspace / "Sources").mkdir(parents=True, exist_ok=True)
    (workspace / "Resources" / "Assets.xcassets" / "AppIcon.appiconset").mkdir(parents=True, exist_ok=True)
    (workspace / "Resources" / "Assets.xcassets" / "AccentColor.colorset").mkdir(parents=True, exist_ok=True)

    project_yml = f"""name: {app_name}
options:
  bundleIdPrefix: {spec['bundlePrefix']}
  deploymentTarget:
    iOS: "26.0"
  xcodeVersion: "26.0"
settings:
  base:
    SWIFT_VERSION: "6.0"
    TARGETED_DEVICE_FAMILY: "1,2"
    GENERATE_INFOPLIST_FILE: YES
    INFOPLIST_KEY_CFBundleDisplayName: "{display_name}"
    INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
    INFOPLIST_KEY_UILaunchScreen_Generation: YES
    INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
    INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
    ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
    ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME: AccentColor
targets:
  {app_name}:
    type: application
    platform: iOS
    deploymentTarget: "26.0"
    sources:
      - path: Sources
      - path: Resources
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: {bundle_id}
        PRODUCT_NAME: {app_name}
"""
    (workspace / "project.yml").write_text(project_yml, encoding="utf-8")

    (workspace / "Resources" / "Assets.xcassets" / "Contents.json").write_text(
        json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n",
        encoding="utf-8",
    )
    (workspace / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "Contents.json").write_text(
        json.dumps(
            {
                "images": [{"idiom": "universal", "platform": "ios", "size": "1024x1024"}],
                "info": {"author": "xcode", "version": 1},
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    (workspace / "Resources" / "Assets.xcassets" / "AccentColor.colorset" / "Contents.json").write_text(
        json.dumps(
            {
                "colors": [{"idiom": "universal"}],
                "info": {"author": "xcode", "version": 1},
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )

    app_swift = f"""import SwiftUI

@main
struct {app_name}App: App {{
    var body: some Scene {{
        WindowGroup {{
            ContentView()
        }}
    }}
}}
"""
    (workspace / "Sources" / f"{app_name}App.swift").write_text(app_swift, encoding="utf-8")

    content_swift = f"""import SwiftUI

struct ContentView: View {{
    var body: some View {{
        Text("{app_name}")
    }}
}}
"""
    (workspace / "Sources" / "ContentView.swift").write_text(content_swift, encoding="utf-8")

    rc, out, err, _ = run_cmd(["xcodegen", "generate"], cwd=workspace, timeout=60)
    if rc != 0:
        raise RuntimeError(f"xcodegen failed for {app_slug}/{arm}: {out}\n{err}")

    return {
        "appName": app_name,
        "scheme": app_name,
        "xcodeproj": f"{app_name}.xcodeproj",
        "bundleID": bundle_id,
        "displayName": display_name,
    }


def set_lickable_plugin(enabled: bool) -> None:
    action = "enable" if enabled else "disable"
    rc, out, err, _ = run_cmd(["agy", "plugin", action, "lickable"], timeout=30)
    if rc != 0:
        raise RuntimeError(f"Failed to {action} lickable plugin: {out}\n{err}")


def verify_build(workspace: Path, xcodeproj: str, scheme: str, simulator: str) -> Tuple[bool, str]:
    rc_gen, out_gen, err_gen, _ = run_cmd(["xcodegen", "generate"], cwd=workspace, timeout=60)
    if rc_gen != 0:
        return False, f"xcodegen failed: {out_gen}\n{err_gen}"

    rc, out, err, dur = run_cmd(
        ["flowdeck", "build", "-w", str(workspace / xcodeproj), "-s", scheme, "-S", simulator, "--json"],
        cwd=workspace,
        timeout=300,
    )
    ok = rc == 0 and ('"success":true' in out or '"success": true' in out)
    return ok, f"flowdeck build ({dur}s): {'PASS' if ok else 'FAIL'}\n{(out + err)[-1200:]}"


def run_lickable_audits(project_dir: Path, build_passed: bool) -> Dict[str, Any]:
    results: Dict[str, Any] = {}
    for key, args in [
        ("detect", [str(LICKABLE_SHIM), "detect", str(project_dir), "--format", "json"]),
        ("contrast", [str(LICKABLE_SHIM), "contrast", str(project_dir), "--format", "json"]),
        (
            "score",
            [
                str(LICKABLE_SHIM),
                "eval",
                "score",
                str(project_dir),
                "--build-passed",
                "true" if build_passed else "false",
                "--format",
                "json",
            ],
        ),
    ]:
        rc, out, err, _ = run_cmd(args, cwd=REPO_ROOT, timeout=120)
        try:
            results[key] = json.loads(out)
        except Exception:
            results[key] = {"exitCode": rc, "rawOutput": out[-1000:], "rawError": err[-1000:]}
    return results


def copy_clean_project(src: Path, dst: Path) -> None:
    if dst.exists():
        shutil.rmtree(dst)
    ignore = shutil.ignore_patterns(
        ".git",
        ".derived-data",
        "DerivedData",
        "xcuserdata",
        ".lickable",
        ".DS_Store",
        "*.xcscmblueprint",
    )
    shutil.copytree(src, dst, ignore=ignore)
    # Remove any xcuserdata nested inside .xcodeproj
    for uc in dst.rglob("xcuserdata"):
        if uc.is_dir():
            shutil.rmtree(uc, ignore_errors=True)
    # Keep .lickable/ignores.json or config.json if authored in with-lickable, but never env.json/tmp
    src_lickable = src / ".lickable"
    if src_lickable.exists():
        for keep in ("config.json", "ignores.json"):
            f = src_lickable / keep
            if f.exists():
                (dst / ".lickable").mkdir(parents=True, exist_ok=True)
                shutil.copy2(f, dst / ".lickable" / keep)


def run_arm(
    app_slug: str,
    arm: str,
    model: str,
    simulator: str,
    timeout_sec: int,
    allow_compile_fix: bool,
    manage_plugin: bool = True,
) -> Dict[str, Any]:
    base_prompt, addendum = parse_prompt_md(app_slug)
    tmp_workspace = Path(f"/tmp/lickable-showcase-workspaces/{app_slug}/{arm}")
    meta = write_scaffold(tmp_workspace, app_slug, arm)

    if arm == "without-lickable":
        full_prompt = (
            f"You are working in the iOS Xcode project at: {tmp_workspace}\n"
            f"Do NOT search outside this directory.\n\n"
            f"{base_prompt}\n"
        )
    else:
        addendum_resolved = addendum.replace("`detect` and `contrast`", f"`{LICKABLE_SHIM} detect .` and `{LICKABLE_SHIM} contrast .`")
        full_prompt = (
            f"You are working in the iOS Xcode project at: {tmp_workspace}\n\n"
            f"{base_prompt}\n\n"
            f"{addendum_resolved}\n"
        )

    plugin_enabled = arm == "with-lickable"
    started_at = dt.datetime.now(dt.timezone.utc).isoformat()
    agy_cmd = [
        "agy",
        "--no-server",
        "--new-project",
        "--model",
        model,
        "--dangerously-skip-permissions",
        "--output-format",
        "json",
        "-p",
        full_prompt,
    ]
    if arm == "without-lickable":
        agy_cmd.insert(3, "--disable-slash-commands")

    compile_fix_attempts = 0
    try:
        if manage_plugin:
            set_lickable_plugin(plugin_enabled)
        rc, out, err, duration = run_cmd(agy_cmd, cwd=tmp_workspace, timeout=timeout_sec)

        build_ok, build_log = verify_build(tmp_workspace, meta["xcodeproj"], meta["scheme"], simulator)
        if not build_ok and allow_compile_fix:
            compile_fix_attempts += 1
            fix_prompt = (
                f"The Xcode project at {tmp_workspace} failed to compile with `flowdeck build`. "
                f"Fix ONLY the Swift compiler errors below while preserving your existing UI design and features, "
                f"then confirm `xcodegen generate && flowdeck build -w {meta['xcodeproj']} -s {meta['scheme']} -S \"{simulator}\"` succeeds.\n\n"
                f"Build output:\n{build_log}\n"
            )
            fix_cmd = agy_cmd[:-1] + [fix_prompt]
            _, _, _, fix_dur = run_cmd(fix_cmd, cwd=tmp_workspace, timeout=420)
            duration = round(duration + fix_dur, 2)
            build_ok, build_log = verify_build(tmp_workspace, meta["xcodeproj"], meta["scheme"], simulator)
    finally:
        if manage_plugin:
            # Always restore lickable plugin to enabled so the user's environment is never left disabled
            set_lickable_plugin(True)

    finished_at = dt.datetime.now(dt.timezone.utc).isoformat()
    dest_dir = SHOWCASE_ROOT / app_slug / arm
    copy_clean_project(tmp_workspace, dest_dir)
    audits = run_lickable_audits(dest_dir, build_ok)

    # Parse agy JSON response if valid
    agy_summary: Dict[str, Any] = {}
    try:
        parsed = json.loads(out)
        if isinstance(parsed, dict):
            agy_summary = {k: v for k, v in parsed.items() if k != "response"}
            if "response" in parsed:
                agy_summary["responsePreview"] = str(parsed["response"])[:1500]
    except Exception:
        agy_summary = {"rawStdoutTail": out[-1200:], "rawStderrTail": err[-800:]}

    swift_files = sorted(str(p.relative_to(dest_dir)) for p in dest_dir.rglob("*.swift"))
    swift_loc = sum(
        len((dest_dir / f).read_text(encoding="utf-8", errors="ignore").splitlines())
        for f in swift_files
    )

    arm_record = {
        "arm": arm,
        "appSlug": app_slug,
        "appName": meta["appName"],
        "bundleID": meta["bundleID"],
        "displayName": meta["displayName"],
        "model": model,
        "harness": "agy",
        "lickablePluginEnabled": plugin_enabled,
        "startedAt": started_at,
        "finishedAt": finished_at,
        "durationSeconds": duration,
        "agyExitCode": rc,
        "compileFixAttempts": compile_fix_attempts,
        "buildPassed": build_ok,
        "buildLogTail": build_log[-800:],
        "swiftFileCount": len(swift_files),
        "swiftFiles": swift_files,
        "swiftLOC": swift_loc,
        "agySummary": agy_summary,
        "audits": audits,
    }

    # Merge into showcase/<app>/run-metadata.json
    meta_path = SHOWCASE_ROOT / app_slug / "run-metadata.json"
    existing: Dict[str, Any] = {}
    if meta_path.exists():
        try:
            existing = json.loads(meta_path.read_text(encoding="utf-8"))
        except Exception:
            existing = {}
    existing.setdefault("appSlug", app_slug)
    existing.setdefault("appName", meta["appName"])
    existing["simulator"] = simulator
    existing.setdefault("arms", {})[arm] = arm_record
    meta_path.write_text(json.dumps(existing, indent=2) + "\n", encoding="utf-8")
    return arm_record


def main() -> int:
    parser = argparse.ArgumentParser(description="Run a Lickable Showcase A/B generation arm.")
    parser.add_argument("--app", choices=sorted(APP_SPECS.keys()), required=True)
    parser.add_argument("--arm", choices=["without-lickable", "with-lickable"], required=True)
    parser.add_argument("--model", default=DEFAULT_MODEL)
    parser.add_argument("--simulator", default=DEFAULT_SIMULATOR)
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--no-compile-fix", action="store_true")
    parser.add_argument("--skip-plugin-toggle", action="store_true")
    args = parser.parse_args()

    rec = run_arm(
        app_slug=args.app,
        arm=args.arm,
        model=args.model,
        simulator=args.simulator,
        timeout_sec=args.timeout,
        allow_compile_fix=not args.no_compile_fix,
        manage_plugin=not args.skip_plugin_toggle,
    )
    print(
        json.dumps(
            {
                "app": rec["appSlug"],
                "arm": rec["arm"],
                "model": rec["model"],
                "durationSeconds": rec["durationSeconds"],
                "buildPassed": rec["buildPassed"],
                "swiftFileCount": rec["swiftFileCount"],
                "swiftLOC": rec["swiftLOC"],
                "detectFindingsCount": len(rec["audits"].get("detect", {}).get("findings", [])),
                "overallScore": rec["audits"].get("score", {}).get("overallScore"),
            },
            indent=2,
        )
    )
    return 0 if rec["buildPassed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
