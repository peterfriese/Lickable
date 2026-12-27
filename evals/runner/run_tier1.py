#!/usr/bin/env python3
"""Tier 1 Deterministic Runner: `swift test` + `lickable eval tier1 --format json`."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, Optional

sys.path.insert(0, str(Path(__file__).resolve().parent))
import common  # noqa: E402


def run_tier1(
    split: str = "train",
    rebuild: bool = False,
    run_swift_tests: bool = True,
    config: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    cfg = config or common.load_config()
    max_clean_fpr = float(cfg.get("guardrails", {}).get("maxCleanAppFPR", 0.0))

    swift_tests_passed = True
    swift_test_summary = "skipped"
    if run_swift_tests and cfg.get("guardrails", {}).get("requireSwiftTestsPass", True):
        rc, out, err, dur = common.run_cmd(
            ["swift", "test", "--package-path", str(common.CLI_DIR)],
            cwd=common.REPO_ROOT,
            timeout=300,
        )
        swift_tests_passed = rc == 0
        swift_test_summary = f"PASS ({dur}s)" if swift_tests_passed else f"FAIL (rc={rc}): {(out + err)[-600:]}"

    lickable_bin = common.resolve_lickable_bin(rebuild=rebuild)
    rc, out, err, dur = common.run_cmd(
        [
            str(lickable_bin),
            "eval",
            "tier1",
            str(common.REPO_ROOT),
            "--split",
            split,
            "--max-clean-fpr",
            str(max_clean_fpr),
            "--format",
            "json",
        ],
        cwd=common.REPO_ROOT,
        timeout=120,
    )
    if rc != 0:
        raise RuntimeError(f"lickable eval tier1 failed (rc={rc}):\n{out}\n{err}")

    report = json.loads(out)
    guardrails = list(report.get("guardrails", []))
    guardrails.insert(
        0,
        {
            "id": "GR-SWIFT-TESTS",
            "name": "Swift CLI Unit & AST Tests",
            "passed": swift_tests_passed,
            "detail": swift_test_summary,
        },
    )
    all_ok = swift_tests_passed and bool(report.get("allGuardrailsPassed", False))

    return {
        "tier": 1,
        "split": split,
        "durationSeconds": dur,
        "score": float(report.get("compositeScore", 0.0)),
        "swiftTestsPassed": swift_tests_passed,
        "guardrails": guardrails,
        "allGuardrailsPassed": all_ok,
        "components": report.get("components", {}),
        "corpus": report.get("corpus", {}),
        "hygiene": report.get("hygiene", {}),
        "diagnostics": report.get("diagnostics", []),
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Lickable Tier 1 deterministic eval.")
    parser.add_argument("--split", choices=["train", "holdout", "all"], default="train")
    parser.add_argument("--rebuild", action="store_true")
    parser.add_argument("--skip-swift-tests", action="store_true")
    args = parser.parse_args()

    result = run_tier1(split=args.split, rebuild=args.rebuild, run_swift_tests=not args.skip_swift_tests)
    print(json.dumps(result, indent=2))
    return 0 if result["allGuardrailsPassed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
