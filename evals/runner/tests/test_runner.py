#!/usr/bin/env python3
"""Unit tests for Lickable's eval runner, guardrails, scoring, AX audit, and keep/revert logic."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path
import sys

RUNNER_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RUNNER_DIR))

import common  # noqa: E402
import hill_climb  # noqa: E402
import judge  # noqa: E402
import sim_verify  # noqa: E402


class EvalRunnerUnitTests(unittest.TestCase):
    def setUp(self) -> None:
        self.config = common.load_config()

    def test_scope_guardrails_reject_immutable_and_out_of_scope_files(self) -> None:
        ok_rules, viol_rules = common.check_scope_guardrails(
            ["cli/Sources/LickableRules/Licks/CoreIOS/FixedFontSizeRule.swift"],
            "rules",
            self.config,
        )
        self.assertTrue(ok_rules)
        self.assertEqual(viol_rules, [])

        ok_imm, viol_imm = common.check_scope_guardrails(
            ["evals/corpus/train/ast-cases/pos-core-surfaces/case.json"],
            "all",
            self.config,
        )
        self.assertFalse(ok_imm)
        self.assertTrue(any("Immutable path" in v for v in viol_imm))

        ok_cross, viol_cross = common.check_scope_guardrails(
            ["skills/lickable/SKILL.md"],
            "rules",
            self.config,
        )
        self.assertFalse(ok_cross)
        self.assertTrue(any("Out-of-scope" in v for v in viol_cross))

        # Runner-owned ledger.tsv filtered from candidate changes before guardrail check
        pre_dirty = {"evals/results/ledger.tsv"}
        post_dirty = {"evals/results/ledger.tsv", "cli/Sources/LickableRules/Licks/CoreIOS/FixedColumnGridRule.swift"}
        candidate = sorted(f for f in (post_dirty - pre_dirty) if f != "evals/results/ledger.tsv")
        ok_filtered, viol_filtered = common.check_scope_guardrails(candidate, "rules", self.config)
        self.assertTrue(ok_filtered)
        self.assertEqual(viol_filtered, [])

    def test_composite_score_weighting_across_profiles(self) -> None:
        fast = common.compute_composite_score("fast", {"tier1": 88.5}, self.config)
        self.assertEqual(fast, 88.5)

        standard = common.compute_composite_score(
            "standard",
            {"tier1": 80.0, "tier2": 90.0, "tier3": 100.0},
            self.config,
        )
        # 0.25*80 + 0.35*90 + 0.40*100 = 20 + 31.5 + 40 = 91.5
        self.assertEqual(standard, 91.5)

        full = common.compute_composite_score(
            "full",
            {"tier1": 80.0, "tier2": 80.0, "tier3": 100.0, "tier4": 100.0},
            self.config,
        )
        # 0.20*80 + 0.25*80 + 0.30*100 + 0.25*100 = 16 + 20 + 30 + 25 = 91.0
        self.assertEqual(full, 91.0)

    def test_keep_revert_gate_enforces_guardrails_and_min_delta(self) -> None:
        keep, _ = hill_climb.should_keep(85.0, 84.0, min_delta=0.5, guardrails_ok=True, diff_lines=10)
        self.assertTrue(keep)

        keep_fail_gr, reason_gr = hill_climb.should_keep(99.0, 84.0, min_delta=0.5, guardrails_ok=False, diff_lines=10)
        self.assertFalse(keep_fail_gr)
        self.assertEqual(reason_gr, "guardrail-failed")

        keep_small, _ = hill_climb.should_keep(84.1, 84.0, min_delta=0.5, guardrails_ok=True, diff_lines=5)
        self.assertFalse(keep_small)

    def test_extract_json_block_handles_fenced_and_raw(self) -> None:
        raw = '{"winner": "A", "confidence": 0.9}'
        self.assertEqual(common.extract_json_block(raw)["winner"], "A")

        fenced = 'Here is my verdict:\n```json\n{"overall_score_100": 92.5, "restraint_veto": false}\n```\nDone.'
        parsed = common.extract_json_block(fenced)
        self.assertEqual(parsed["overall_score_100"], 92.5)
        self.assertFalse(parsed["restraint_veto"])

    def test_ax_tree_audit_flags_unlabelled_and_undersized_controls(self) -> None:
        tree = {
            "accessibility": {
                "tree": [
                    {"role": "Button", "label": "Save Note", "frame": {"width": 88, "height": 44}},
                    {"role": "Button", "label": "", "frame": {"width": 28, "height": 28}},
                    {"role": "Button", "label": "plus.circle.fill", "frame": {"width": 44, "height": 44}},
                ]
            }
        }
        res = sim_verify.audit_ax_tree_nodes(tree, min_touch_pt=44.0)
        self.assertEqual(res["totalInteractive"], 3)
        self.assertEqual(len(res["unlabelledControls"]), 2)
        self.assertEqual(len(res["undersizedControls"]), 1)
        self.assertLess(res["axScore"], 50.0)

    def test_pairwise_ab_randomization_maps_winner_back_correctly(self) -> None:
        cand = {"taskID": "t1", "tier2Score": 90.0, "diff": "+clean", "agentOutput": "ok"}
        base = {"taskID": "t1", "tier2Score": 60.0, "diff": "+old", "agentOutput": "old"}
        res = judge.grade_pairwise_ab(cand, base, backend="mock", trials=4, config=self.config)
        self.assertEqual(res["wins"], 4)
        self.assertEqual(res["losses"], 0)
        self.assertEqual(res["winRate"], 1.0)

    def test_ledger_and_html_dashboard_generation(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            ledger = tmp_path / "ledger.tsv"
            row = {
                "run_id": "test-run",
                "iteration": 0,
                "timestamp": "2026-12-27T00:00:00Z",
                "profile": "fast",
                "split": "train",
                "target": "rules",
                "status": "baseline",
                "composite_score": 85.0,
                "delta": 0.0,
                "tier1": 85.0,
                "guardrails_ok": True,
                "commit": "abc1234",
                "hypothesis": "Baseline",
            }
            common.append_ledger_row(row, ledger_path=ledger)
            rows = common.read_ledger(ledger_path=ledger)
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0]["run_id"], "test-run")

            dash = common.render_html_dashboard(
                run_id="test-run",
                profile="fast",
                target="rules",
                history=[row],
                holdout_checks=[{"at_iteration": 0, "composite_score": 95.0, "delta_from_baseline": 0.0, "overfit_warning": False}],
                output_path=tmp_path / "dashboard.html",
            )
            self.assertTrue(dash.exists())
            self.assertIn("Lickable Hill-Climbing Trajectory", dash.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
