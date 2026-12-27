#!/usr/bin/env python3
"""Shared utilities, git guardrails, ledger I/O, and HTML dashboard rendering for Lickable evals."""

from __future__ import annotations

import csv
import datetime as dt
import html
import json
import os
import re
import shutil
import subprocess
import time
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Tuple

RUNNER_DIR = Path(__file__).resolve().parent
EVALS_DIR = RUNNER_DIR.parent
REPO_ROOT = EVALS_DIR.parent
CLI_DIR = REPO_ROOT / "cli"
CORPUS_DIR = EVALS_DIR / "corpus"
RUBRICS_DIR = EVALS_DIR / "rubrics"
RESULTS_DIR = EVALS_DIR / "results"
LEDGER_PATH = RESULTS_DIR / "ledger.tsv"

LEDGER_COLUMNS = [
    "run_id",
    "iteration",
    "timestamp",
    "profile",
    "split",
    "target",
    "status",
    "composite_score",
    "delta",
    "tier1",
    "tier2",
    "tier3",
    "tier4",
    "guardrails_ok",
    "commit",
    "hypothesis",
]


def utc_now_iso() -> str:
    return dt.datetime.now(dt.timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def make_run_id(prefix: str = "eval") -> str:
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%d-%H%M%S")
    return f"{prefix}-{stamp}"


def load_config(config_path: Optional[Path] = None) -> Dict[str, Any]:
    path = config_path or (EVALS_DIR / "config.json")
    with open(path, "r", encoding="utf-8") as fh:
        return json.load(fh)


def run_cmd(
    cmd: List[str],
    cwd: Optional[Path] = None,
    input_text: Optional[str] = None,
    timeout: int = 300,
    env: Optional[Dict[str, str]] = None,
) -> Tuple[int, str, str, float]:
    start = time.monotonic()
    merged_env = os.environ.copy()
    if env:
        merged_env.update(env)
    try:
        proc = subprocess.run(
            cmd,
            cwd=str(cwd) if cwd else None,
            input=input_text,
            capture_output=True,
            text=True,
            timeout=timeout,
            env=merged_env,
        )
        return proc.returncode, proc.stdout, proc.stderr, round(time.monotonic() - start, 3)
    except subprocess.TimeoutExpired as exc:
        return 124, exc.stdout or "", f"Command timed out after {timeout}s: {' '.join(cmd)}", round(time.monotonic() - start, 3)
    except FileNotFoundError as exc:
        return 127, "", f"Executable not found: {exc}", round(time.monotonic() - start, 3)


def resolve_lickable_bin(rebuild: bool = False) -> Path:
    debug_bin = CLI_DIR / ".build" / "debug" / "lickable"
    release_bin = CLI_DIR / ".build" / "release" / "lickable"

    if rebuild or (not debug_bin.exists() and not release_bin.exists()):
        rc, out, err, _ = run_cmd(["swift", "build", "--package-path", str(CLI_DIR)], cwd=REPO_ROOT, timeout=300)
        if rc != 0:
            raise RuntimeError(f"Failed to build lickable CLI:\n{out}\n{err}")

    if debug_bin.exists():
        # Prefer debug during iterative dev/climbing because `swift build` updates debug
        if release_bin.exists() and release_bin.stat().st_mtime > debug_bin.stat().st_mtime:
            return release_bin
        return debug_bin
    if release_bin.exists():
        return release_bin
    raise RuntimeError("Could not locate compiled lickable binary under cli/.build/")


def extract_json_block(text: str) -> Dict[str, Any]:
    """Robustly parse JSON object from raw or markdown-fenced LLM output."""
    stripped = text.strip()
    if not stripped:
        raise ValueError("Empty response text")

    # 1. Direct JSON parse
    try:
        parsed = json.loads(stripped)
        if isinstance(parsed, dict):
            return parsed
    except json.JSONDecodeError:
        pass

    # 2. Markdown ```json ... ``` block
    fenced = re.findall(r"```(?:json)?\s*(\{.*?\})\s*```", stripped, flags=re.DOTALL)
    for candidate in reversed(fenced):
        try:
            parsed = json.loads(candidate)
            if isinstance(parsed, dict):
                return parsed
        except json.JSONDecodeError:
            continue

    # 3. Fallback: outermost { ... }
    first = stripped.find("{")
    last = stripped.rfind("}")
    if first != -1 and last > first:
        parsed = json.loads(stripped[first : last + 1])
        if isinstance(parsed, dict):
            return parsed

    raise ValueError("No valid JSON object found in output")


def git_changed_files(repo_root: Path = REPO_ROOT) -> List[str]:
    rc, out, _, _ = run_cmd(["git", "status", "--porcelain"], cwd=repo_root)
    if rc != 0:
        return []
    files: List[str] = []
    for line in out.splitlines():
        if len(line) < 4:
            continue
        path_part = line[3:].strip()
        if " -> " in path_part:
            path_part = path_part.split(" -> ", 1)[1].strip()
        files.append(path_part)
    return sorted(set(files))


def git_head_short(repo_root: Path = REPO_ROOT) -> str:
    rc, out, _, _ = run_cmd(["git", "rev-parse", "--short", "HEAD"], cwd=repo_root)
    return out.strip() if rc == 0 else "unknown"


def git_diff_stat_lines(repo_root: Path = REPO_ROOT) -> int:
    rc, out, _, _ = run_cmd(["git", "diff", "--numstat"], cwd=repo_root)
    if rc != 0:
        return 0
    total = 0
    for line in out.splitlines():
        parts = line.split("\t")
        if len(parts) >= 2 and parts[0].isdigit() and parts[1].isdigit():
            total += int(parts[0]) + int(parts[1])
    return total


def matches_prefix(path: str, prefix: str) -> bool:
    norm_path = path.lstrip("./")
    norm_prefix = prefix.lstrip("./")
    if norm_prefix.endswith("/"):
        return norm_path.startswith(norm_prefix)
    return norm_path == norm_prefix or norm_path.startswith(norm_prefix + "/")


def check_scope_guardrails(
    changed_files: Iterable[str],
    target_scope: str,
    config: Dict[str, Any],
) -> Tuple[bool, List[str]]:
    """Enforce immutable eval harness paths and allowed mutable scope."""
    violations: List[str] = []
    immutable_paths: List[str] = config.get("immutablePaths", [])
    allowed_prefixes: List[str] = config.get("mutableScopes", {}).get(target_scope, [])

    for rel_path in changed_files:
        for imm in immutable_paths:
            if matches_prefix(rel_path, imm):
                violations.append(f"Immutable path modified: {rel_path} (matches {imm})")
                break
        else:
            if allowed_prefixes and not any(matches_prefix(rel_path, p) for p in allowed_prefixes):
                violations.append(f"Out-of-scope file modified for target='{target_scope}': {rel_path}")

    return len(violations) == 0, violations


def compute_composite_score(
    profile_name: str,
    tier_scores: Dict[str, Optional[float]],
    config: Dict[str, Any],
) -> float:
    profile = config["profiles"][profile_name]
    weights: Dict[str, float] = profile["weights"]
    weighted_sum = 0.0
    total_weight = 0.0
    for tier_key, weight in weights.items():
        val = tier_scores.get(tier_key)
        if val is not None:
            weighted_sum += float(val) * float(weight)
            total_weight += float(weight)
    if total_weight <= 0.0:
        return 0.0
    return round(weighted_sum / total_weight, 2)


def append_ledger_row(row: Dict[str, Any], ledger_path: Path = LEDGER_PATH) -> None:
    ledger_path.parent.mkdir(parents=True, exist_ok=True)
    write_header = not ledger_path.exists() or ledger_path.stat().st_size == 0
    with open(ledger_path, "a", encoding="utf-8", newline="") as fh:
        writer = csv.DictWriter(fh, fieldnames=LEDGER_COLUMNS, delimiter="\t", extrasaction="ignore")
        if write_header:
            writer.writeheader()
        sanitized = {}
        for col in LEDGER_COLUMNS:
            val = row.get(col, "")
            if val is None:
                sanitized[col] = ""
            else:
                sanitized[col] = str(val).replace("\t", " ").replace("\n", " ").strip()
        writer.writerow(sanitized)


def read_ledger(ledger_path: Path = LEDGER_PATH) -> List[Dict[str, str]]:
    if not ledger_path.exists():
        return []
    with open(ledger_path, "r", encoding="utf-8", newline="") as fh:
        return list(csv.DictReader(fh, delimiter="\t"))


def render_html_dashboard(
    run_id: str,
    profile: str,
    target: str,
    history: List[Dict[str, Any]],
    holdout_checks: List[Dict[str, Any]],
    output_path: Path,
) -> Path:
    """Generate a self-contained single-file HTML trajectory dashboard for a climb run."""
    width, height = 760, 240
    pad_l, pad_r, pad_t, pad_b = 48, 24, 20, 36
    plot_w = width - pad_l - pad_r
    plot_h = height - pad_t - pad_b

    scores = [float(h["composite_score"]) for h in history] if history else [0.0]
    min_y = max(0.0, min(scores) - 5.0)
    max_y = min(100.0, max(scores) + 5.0)
    if max_y - min_y < 10.0:
        min_y = max(0.0, min_y - 5.0)
        max_y = min(100.0, max_y + 5.0)

    def pt_x(idx: int) -> float:
        if len(history) <= 1:
            return pad_l + plot_w / 2.0
        return pad_l + (idx / (len(history) - 1)) * plot_w

    def pt_y(score: float) -> float:
        ratio = (score - min_y) / max(1e-6, (max_y - min_y))
        return pad_t + plot_h - ratio * plot_h

    polyline_pts = " ".join(f"{pt_x(i):.1f},{pt_y(float(h['composite_score'])):.1f}" for i, h in enumerate(history))
    circles = []
    for i, h in enumerate(history):
        status = h.get("status", "")
        fill = "#16a34a" if status in ("baseline", "kept") else "#dc2626"
        circles.append(
            f'<circle cx="{pt_x(i):.1f}" cy="{pt_y(float(h["composite_score"])):.1f}" r="5" fill="{fill}" stroke="#ffffff" stroke-width="1.5">'
            f'<title>Iter {h["iteration"]} ({status}): {h["composite_score"]}</title></circle>'
        )

    rows_html = []
    for h in history:
        status = h.get("status", "")
        badge_cls = "kept" if status in ("baseline", "kept") else "reverted"
        delta = h.get("delta", 0.0)
        delta_str = f"{delta:+.2f}" if isinstance(delta, (int, float)) else str(delta)
        rows_html.append(
            f"<tr>"
            f"<td>{h['iteration']}</td>"
            f"<td><span class='badge {badge_cls}'>{html.escape(status)}</span></td>"
            f"<td><strong>{float(h['composite_score']):.2f}</strong></td>"
            f"<td>{html.escape(delta_str)}</td>"
            f"<td>{html.escape(str(h.get('tier1', '—')))}</td>"
            f"<td>{html.escape(str(h.get('tier2', '—')))}</td>"
            f"<td>{html.escape(str(h.get('tier3', '—')))}</td>"
            f"<td>{html.escape(str(h.get('tier4', '—')))}</td>"
            f"<td>{'PASS' if h.get('guardrails_ok') else 'FAIL'}</td>"
            f"<td>{html.escape(str(h.get('hypothesis', '')))}</td>"
            f"</tr>"
        )

    holdout_rows = []
    for hc in holdout_checks:
        holdout_rows.append(
            f"<tr><td>{hc.get('at_iteration')}</td>"
            f"<td><strong>{float(hc.get('composite_score', 0.0)):.2f}</strong></td>"
            f"<td>{float(hc.get('delta_from_baseline', 0.0)):+.2f}</td>"
            f"<td>{'OVERFIT WARNING' if hc.get('overfit_warning') else 'OK'}</td></tr>"
        )

    doc = f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>Lickable Hill-Climb Dashboard — {html.escape(run_id)}</title>
<style>
  :root {{ color-scheme: light dark; font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif; }}
  body {{ margin: 0; padding: 32px; max-width: 1080px; margin-inline: auto; background: Canvas; color: CanvasText; }}
  h1 {{ margin: 0 0 6px; font-size: 24px; letter-spacing: -0.02em; }}
  .meta {{ color: GrayText; margin-bottom: 24px; font-size: 14px; }}
  .card {{ border: 1px solid color-mix(in srgb, CanvasText 14%, transparent); border-radius: 14px; padding: 20px; margin-bottom: 20px; }}
  table {{ width: 100%; border-collapse: collapse; font-size: 13px; }}
  th, td {{ text-align: left; padding: 8px 10px; border-bottom: 1px solid color-mix(in srgb, CanvasText 10%, transparent); }}
  th {{ font-weight: 600; color: GrayText; }}
  .badge {{ display: inline-block; padding: 2px 8px; border-radius: 999px; font-size: 11px; font-weight: 600; text-transform: uppercase; }}
  .badge.kept {{ background: color-mix(in srgb, #16a34a 18%, transparent); color: #16a34a; }}
  .badge.reverted {{ background: color-mix(in srgb, #dc2626 18%, transparent); color: #dc2626; }}
  svg {{ width: 100%; height: auto; display: block; }}
</style>
</head>
<body>
  <h1>Lickable Hill-Climbing Trajectory</h1>
  <div class="meta">Run: <code>{html.escape(run_id)}</code> · Profile: <code>{html.escape(profile)}</code> · Target: <code>{html.escape(target)}</code></div>

  <div class="card">
    <svg viewBox="0 0 {width} {height}" role="img" aria-label="Composite score trajectory">
      <line x1="{pad_l}" y1="{pad_t}" x2="{pad_l}" y2="{pad_t + plot_h}" stroke="currentColor" stroke-opacity="0.25" />
      <line x1="{pad_l}" y1="{pad_t + plot_h}" x2="{pad_l + plot_w}" y2="{pad_t + plot_h}" stroke="currentColor" stroke-opacity="0.25" />
      <text x="{pad_l - 8}" y="{pad_t + 6}" text-anchor="end" font-size="11" fill="currentColor" opacity="0.65">{max_y:.0f}</text>
      <text x="{pad_l - 8}" y="{pad_t + plot_h}" text-anchor="end" font-size="11" fill="currentColor" opacity="0.65">{min_y:.0f}</text>
      <polyline fill="none" stroke="#2563eb" stroke-width="2.5" points="{polyline_pts}" />
      {"".join(circles)}
    </svg>
  </div>

  <div class="card">
    <h2 style="margin-top:0;font-size:16px;">Experiment Ledger</h2>
    <table>
      <thead>
        <tr><th>Iter</th><th>Status</th><th>Score</th><th>Delta</th><th>T1</th><th>T2</th><th>T3</th><th>T4</th><th>Guardrails</th><th>Hypothesis</th></tr>
      </thead>
      <tbody>
        {"".join(rows_html)}
      </tbody>
    </table>
  </div>

  <div class="card">
    <h2 style="margin-top:0;font-size:16px;">Frozen Holdout Generalization Checks</h2>
    <table>
      <thead><tr><th>At Iteration</th><th>Holdout Score</th><th>Delta vs Baseline</th><th>Status</th></tr></thead>
      <tbody>{"".join(holdout_rows) if holdout_rows else "<tr><td colspan='4'>No holdout checks recorded in this run.</td></tr>"}</tbody>
    </table>
  </div>
</body>
</html>
"""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(doc, encoding="utf-8")
    return output_path
