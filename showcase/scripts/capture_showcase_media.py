#!/usr/bin/env python3
"""
Capture publication-grade screenshots, VoiceOver AX audits, lickable compare
contact sheets + HTML galleries, and ffmpeg side-by-side MP4/GIF screencasts
for a Lickable Showcase app using FlowDeck on a live iOS Simulator.
"""

from __future__ import annotations

import argparse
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
DEFAULT_SIMULATOR = "iPhone 18 Pro"


def run_cmd(
    cmd: List[str],
    cwd: Optional[Path] = None,
    timeout: int = 240,
) -> Tuple[int, str, str]:
    proc = subprocess.run(
        cmd,
        cwd=str(cwd) if cwd else None,
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    return proc.returncode, proc.stdout, proc.stderr


def audit_ax_tree(tree_obj: Any, min_touch_pt: float = 44.0) -> Dict[str, Any]:
    """Audit real interactive controls (excluding system container roles like TabGroup)."""
    interactive_exact = {"button", "link", "switch", "toggle", "tab", "slider"}
    sf_symbol_pattern = re.compile(r"^[a-z0-9]+(\.[a-z0-9]+)+$")

    total_interactive = 0
    unlabelled: List[Dict[str, Any]] = []
    undersized: List[Dict[str, Any]] = []

    def walk(node: Any) -> None:
        nonlocal total_interactive
        if isinstance(node, list):
            for child in node:
                walk(child)
            return
        if not isinstance(node, dict):
            return

        role = str(node.get("role") or node.get("type") or node.get("elementType") or "").lower().strip()
        traits = " ".join(str(t).lower() for t in (node.get("traits") or []))
        is_interactive = (role in interactive_exact) or ("button" in traits and role != "tabgroup")

        if is_interactive:
            total_interactive += 1
            label = str(node.get("label") or node.get("AXLabel") or node.get("title") or "").strip()
            if not label or label.lower() in {"button", "image", "icon"} or sf_symbol_pattern.match(label):
                unlabelled.append({"role": role, "label": label})

            frame = node.get("frame") or {}
            if isinstance(frame, dict):
                w = frame.get("width")
                h = frame.get("height")
                if isinstance(w, (int, float)) and isinstance(h, (int, float)):
                    if (0 < w < min_touch_pt) or (0 < h < min_touch_pt):
                        undersized.append({"role": role, "label": label, "width": w, "height": h})

        for key in ("accessibility", "tree", "children", "elements", "subviews", "nodes"):
            if key in node:
                walk(node[key])

    walk(tree_obj)
    defects = len(unlabelled) + len(undersized)
    ax_score = 100.0 if total_interactive == 0 else max(0.0, round(100.0 - (defects / total_interactive) * 100.0, 2))
    return {
        "totalInteractive": total_interactive,
        "unlabelledCount": len(unlabelled),
        "unlabelledControls": unlabelled,
        "undersizedCount": len(undersized),
        "undersizedControls": undersized,
        "axScore": ax_score,
    }


def set_clean_status_bar(simulator: str) -> None:
    run_cmd(
        [
            "flowdeck",
            "simulator",
            "status-bar",
            "override",
            "-S",
            simulator,
            "--time",
            "9:41",
            "--data-network",
            "wifi",
            "--wifi-mode",
            "active",
            "--wifi-bars",
            "3",
            "--cellular-mode",
            "active",
            "--cellular-bars",
            "4",
            "--battery-state",
            "charged",
            "--battery-level",
            "100",
        ],
        timeout=30,
    )


def clear_status_bar(simulator: str) -> None:
    run_cmd(["flowdeck", "simulator", "status-bar", "clear", "-S", simulator], timeout=30)


def reset_sim_ui(simulator: str, appearance: str = "light", content_size: str = "large") -> None:
    run_cmd(["flowdeck", "simulator", "appearance", "set", appearance, "-S", simulator], timeout=20)
    run_cmd(["flowdeck", "simulator", "content-size", "set", content_size, "-S", simulator], timeout=20)


def launch_clean(app_dir: Path, xcodeproj: str, scheme: str, simulator: str) -> Tuple[bool, str]:
    # Press Home twice so the previous app isn't shown as a top-left status-bar breadcrumb
    run_cmd(["flowdeck", "simulator", "button", "home", "-S", simulator], timeout=15)
    time.sleep(0.6)
    rc, out, err = run_cmd(
        ["flowdeck", "run", "-w", str(app_dir / xcodeproj), "-s", scheme, "-S", simulator, "--json"],
        cwd=app_dir,
        timeout=240,
    )
    launched = rc == 0 and ('"success":true' in out or '"success": true' in out)
    time.sleep(1.8)
    return launched, (out + err)[-600:]


def snap(simulator: str, out_png: Path, dump_tree_to: Optional[Path] = None) -> Optional[Dict[str, Any]]:
    rc, out, _ = run_cmd(
        ["flowdeck", "ui", "simulator", "screen", "-S", simulator, "--screenshot", "-o", str(out_png), "--json"],
        timeout=30,
    )
    if rc == 0 and out_png.exists() and out.strip():
        if dump_tree_to:
            dump_tree_to.write_text(out, encoding="utf-8")
        try:
            return json.loads(out)
        except Exception:
            return None
    return None


def tap_point(simulator: str, x: int, y: int, wait: float = 0.9) -> None:
    run_cmd(["flowdeck", "ui", "simulator", "tap", "--point", f"{x},{y}", "-S", simulator, "--no-screen"], timeout=20)
    time.sleep(wait)


def swipe_down(simulator: str, wait: float = 0.8) -> None:
    run_cmd(
        ["flowdeck", "ui", "simulator", "swipe", "down", "-S", simulator, "--no-screen"],
        timeout=20,
    )
    time.sleep(wait)


def scroll_down(simulator: str, wait: float = 0.8) -> None:
    run_cmd(
        ["flowdeck", "ui", "simulator", "scroll", "down", "-S", simulator, "--no-screen"],
        timeout=20,
    )
    time.sleep(wait)


def go_back(simulator: str, wait: float = 0.9) -> None:
    tap_point(simulator, 34, 84, wait=wait)


def capture_secondary_and_walkthrough(
    app_slug: str,
    arm: str,
    app_dir: Path,
    xcodeproj: str,
    scheme: str,
    out_dir: Path,
    simulator: str,
) -> Dict[str, str]:
    """Capture paired secondary screens + a live 12-16s interactive walkthrough MP4."""
    extra_shots: Dict[str, str] = {}
    reset_sim_ui(simulator, "light", "large")
    time.sleep(0.6)

    # Re-launch fresh so navigation state is clean
    launch_clean(app_dir, xcodeproj, scheme, simulator)

    mp4_path = out_dir / "walkthrough.mp4"
    stop_file = Path(f"/tmp/flowdeck-stop-{app_slug}-{arm}-{os.getpid()}")
    stop_file.unlink(missing_ok=True)
    mp4_path.unlink(missing_ok=True)

    rec_proc = subprocess.Popen(
        [
            "flowdeck",
            "simulator",
            "record",
            "-S",
            simulator,
            "--output-file",
            str(mp4_path),
            "--stop-file",
            str(stop_file),
            "--codec",
            "h264",
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )

    try:
        time.sleep(1.2)

        if app_slug == "roastlog":
            # 1. Scroll brew list gently
            scroll_down(simulator, wait=1.0)
            # 2. Tap first visible brew row to show detail
            tap_point(simulator, 200, 440, wait=1.4)
            p_detail = out_dir / "04-detail-light.png"
            snap(simulator, p_detail)
            extra_shots["04-detail-light.png"] = str(p_detail)
            # 3. Return to journal
            go_back(simulator, wait=1.0)
            # 4. Switch to Timer tab and start timer
            tap_point(simulator, 252, 816, wait=1.2)
            p_timer = out_dir / "05-timer-light.png"
            snap(simulator, p_timer)
            extra_shots["05-timer-light.png"] = str(p_timer)
            # Tap primary play/start control near lower center to show live ticking timer
            tap_point(simulator, 201, 630, wait=2.2)
            # 5. Return to Journal tab and open Log New Brew sheet
            tap_point(simulator, 150, 816, wait=1.0)
            tap_point(simulator, 364, 84, wait=1.4)
            p_sheet = out_dir / "06-sheet-light.png"
            snap(simulator, p_sheet)
            extra_shots["06-sheet-light.png"] = str(p_sheet)
            time.sleep(1.0)

        elif app_slug == "spindle":
            # 1. Scroll vinyl grid slightly then back
            scroll_down(simulator, wait=1.0)
            run_cmd(["flowdeck", "ui", "simulator", "scroll", "up", "-S", simulator, "--no-screen"], timeout=20)
            time.sleep(1.0)
            # 2. Tap Kind of Blue sleeve
            tap_point(simulator, 104, 380, wait=1.5)
            p_detail = out_dir / "04-detail-light.png"
            snap(simulator, p_detail)
            extra_shots["04-detail-light.png"] = str(p_detail)
            scroll_down(simulator, wait=1.0)
            # 3. Navigate back to library
            go_back(simulator, wait=1.1)
            # 4. Tap Now Spinning floating bar to open queue sheet
            tap_point(simulator, 130, 804, wait=1.5)
            p_queue = out_dir / "05-queue-light.png"
            snap(simulator, p_queue)
            extra_shots["05-queue-light.png"] = str(p_queue)
            time.sleep(1.0)
            # Dismiss queue sheet by swiping down from top grabber
            run_cmd(
                ["flowdeck", "ui", "simulator", "swipe", "--from", "201,120", "--to", "201,720", "-S", simulator, "--no-screen"],
                timeout=20,
            )
            time.sleep(1.2)
            # 5. Tap top-right + to open Add Record sheet
            tap_point(simulator, 364, 84, wait=1.4)
            p_sheet = out_dir / "06-sheet-light.png"
            snap(simulator, p_sheet)
            extra_shots["06-sheet-light.png"] = str(p_sheet)
            time.sleep(1.0)

        elif app_slug == "tripledger":
            # 1. Scroll expense list
            scroll_down(simulator, wait=1.0)
            # 2. Switch to Balances tab
            tap_point(simulator, 252, 816, wait=1.5)
            p_bal = out_dir / "04-balances-light.png"
            snap(simulator, p_bal)
            extra_shots["04-balances-light.png"] = str(p_bal)
            scroll_down(simulator, wait=1.2)
            # 3. Switch back to Expenses tab
            tap_point(simulator, 150, 816, wait=1.1)
            # 4. Tap top-right + to open Add Expense sheet
            tap_point(simulator, 364, 84, wait=1.5)
            p_sheet = out_dir / "05-sheet-light.png"
            snap(simulator, p_sheet)
            extra_shots["05-sheet-light.png"] = str(p_sheet)
            time.sleep(1.2)

    finally:
        stop_file.write_text("stop\n", encoding="utf-8")
        try:
            rec_proc.wait(timeout=20)
        except subprocess.TimeoutExpired:
            rec_proc.terminate()
            rec_proc.wait(timeout=10)
        stop_file.unlink(missing_ok=True)

    return extra_shots


def capture_full_arm(
    app_slug: str,
    arm: str,
    app_dir: Path,
    xcodeproj: str,
    scheme: str,
    out_dir: Path,
    simulator: str,
) -> Dict[str, Any]:
    out_dir.mkdir(parents=True, exist_ok=True)
    # Remove old PNGs so compare pairs stay clean
    for old in out_dir.glob("*.png"):
        old.unlink()

    reset_sim_ui(simulator, "light", "large")
    time.sleep(0.5)
    launched, detail = launch_clean(app_dir, xcodeproj, scheme, simulator)
    if not launched:
        return {"launched": False, "error": detail}

    captured: Dict[str, str] = {}
    ax_audit: Dict[str, Any] = {}

    states = [
        ("01-home-light.png", "light", "large"),
        ("02-home-dark.png", "dark", "large"),
        ("03-home-ax3.png", "light", "accessibility-extra-large"),
    ]
    for idx, (filename, appearance, content_size) in enumerate(states):
        reset_sim_ui(simulator, appearance, content_size)
        time.sleep(1.0)
        png_path = out_dir / filename
        tree_file = (out_dir / "ax-tree.json") if idx == 0 else None
        tree = snap(simulator, png_path, dump_tree_to=tree_file)
        if png_path.exists():
            captured[filename] = str(png_path)
            if idx == 0 and tree is not None:
                ax_audit = audit_ax_tree(tree)

    extra = capture_secondary_and_walkthrough(app_slug, arm, app_dir, xcodeproj, scheme, out_dir, simulator)
    captured.update(extra)

    reset_sim_ui(simulator, "light", "large")
    mp4 = out_dir / "walkthrough.mp4"
    return {
        "launched": True,
        "screenshots": captured,
        "walkthroughMP4": str(mp4) if mp4.exists() else None,
        "axAudit": ax_audit,
    }


def render_video_header_png(out_png: Path, width: int, height: int, title_left: str, title_right: str) -> None:
    """Render a crisp SF-Pro side-by-side banner PNG via native macOS CoreGraphics/CoreText."""
    swift_code = f"""
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let w = {width}
let h = {height}
let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {{ exit(1) }}

ctx.setFillColor(CGColor(red: 0.067, green: 0.075, blue: 0.094, alpha: 1.0))
ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))

func drawPill(text: String, centerX: CGFloat, fill: CGColor) {{
    let font = CTFontCreateUIFontForLanguage(.system, 20, nil) ?? CTFontCreateWithName("HelveticaNeue-Bold" as CFString, 20, nil)
    let boldDesc = CTFontCopyFontDescriptor(font)
    let boldFont = CTFontCreateCopyWithSymbolicTraits(font, 20, nil, .boldTrait, .boldTrait) ?? CTFontCreateWithFontDescriptor(boldDesc, 20, nil)
    let attrs: [CFString: Any] = [
        kCTFontAttributeName: boldFont,
        kCTForegroundColorAttributeName: CGColor(red: 1, green: 1, blue: 1, alpha: 1)
    ]
    let attrStr = CFAttributedStringCreate(nil, text as CFString, attrs as CFDictionary)!
    let line = CTLineCreateWithAttributedString(attrStr)
    let bounds = CTLineGetBoundsWithOptions(line, [])
    let pillW = bounds.width + 34
    let pillH: CGFloat = 34
    let pillRect = CGRect(x: centerX - pillW / 2, y: (CGFloat(h) - pillH) / 2, width: pillW, height: pillH)
    let path = CGPath(roundedRect: pillRect, cornerWidth: pillH / 2, cornerHeight: pillH / 2, transform: nil)
    ctx.setFillColor(fill)
    ctx.addPath(path)
    ctx.fillPath()
    ctx.textPosition = CGPoint(x: centerX - bounds.width / 2, y: pillRect.minY + (pillH - bounds.height) / 2 - bounds.minY + 1)
    CTLineDraw(line, ctx)
}}

drawPill(text: {json.dumps(title_left, ensure_ascii=False)}, centerX: CGFloat(w) * 0.25, fill: CGColor(red: 0.145, green: 0.388, blue: 0.922, alpha: 1.0))
drawPill(text: {json.dumps(title_right, ensure_ascii=False)}, centerX: CGFloat(w) * 0.75, fill: CGColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 1.0))

guard let img = ctx.makeImage(),
      let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: {json.dumps(str(out_png))}) as CFURL, UTType.png.identifier as CFString, 1, nil)
else {{ exit(2) }}
CGImageDestinationAddImage(dest, img, nil)
if !CGImageDestinationFinalize(dest) {{ exit(3) }}
"""
    proc = subprocess.run(["swift", "-"], input=swift_code, capture_output=True, text=True, timeout=60)
    if proc.returncode != 0:
        raise RuntimeError(f"Banner render failed: {proc.stderr}")


def compose_side_by_side_video(
    left_mp4: Path,
    right_mp4: Path,
    out_mp4: Path,
    out_gif: Path,
    title_left: str = "A — Without Lickable",
    title_right: str = "B — With Lickable",
) -> Tuple[bool, str]:
    if not left_mp4.exists() or not right_mp4.exists():
        return False, "Missing left or right MP4 recording"

    # Probe first video aspect ratio at target height 880 to compute exact hstack width
    rc_pr, out_pr, _ = run_cmd(
        ["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "json", str(left_mp4)],
        timeout=30,
    )
    target_h = 880
    col_w = 406
    if rc_pr == 0:
        try:
            st = json.loads(out_pr)["streams"][0]
            w0, h0 = int(st["width"]), int(st["height"])
            col_w = int(round((w0 / h0) * target_h))
            if col_w % 2 != 0:
                col_w += 1
        except Exception:
            pass

    gap = 16
    total_w = col_w * 2 + gap
    header_h = 60
    banner_png = out_mp4.with_suffix(".banner.png")
    render_video_header_png(banner_png, total_w, header_h, title_left, title_right)

    filter_complex = (
        f"[0:v]scale={col_w}:{target_h}:flags=lanczos,pad={col_w + gap}:{target_h}:0:0:color=#111318[left];"
        f"[1:v]scale={col_w}:{target_h}:flags=lanczos[right];"
        f"[left][right]hstack=inputs=2:shortest=1[body];"
        f"[2:v]format=yuv420p[hdr];"
        f"[hdr][body]vstack=inputs=2[v]"
    )
    rc_mp4, _, err_m = run_cmd(
        [
            "ffmpeg",
            "-y",
            "-i",
            str(left_mp4),
            "-i",
            str(right_mp4),
            "-i",
            str(banner_png),
            "-filter_complex",
            filter_complex,
            "-map",
            "[v]",
            "-c:v",
            "libx264",
            "-crf",
            "25",
            "-pix_fmt",
            "yuv420p",
            "-movflags",
            "+faststart",
            str(out_mp4),
        ],
        timeout=180,
    )
    banner_png.unlink(missing_ok=True)
    if rc_mp4 != 0:
        return False, f"ffmpeg mp4 failed: {err_m[-600:]}"

    palette = out_gif.with_suffix(".palette.png")
    rc_p, _, err_p = run_cmd(
        [
            "ffmpeg",
            "-y",
            "-i",
            str(out_mp4),
            "-vf",
            "fps=8,scale=560:-1:flags=lanczos,palettegen=max_colors=96",
            str(palette),
        ],
        timeout=120,
    )
    if rc_p != 0:
        return False, f"ffmpeg palette failed: {err_p[-400:]}"

    rc_g, _, err_g = run_cmd(
        [
            "ffmpeg",
            "-y",
            "-i",
            str(out_mp4),
            "-i",
            str(palette),
            "-lavfi",
            "fps=8,scale=560:-1:flags=lanczos[x];[x][1:v]paletteuse=dither=bayer:bayer_scale=3",
            str(out_gif),
        ],
        timeout=120,
    )
    palette.unlink(missing_ok=True)
    if rc_g != 0:
        return False, f"ffmpeg gif failed: {err_g[-400:]}"

    return True, f"Generated {out_mp4.name} ({out_mp4.stat().st_size // 1024} KB) and {out_gif.name} ({out_gif.stat().st_size // 1024} KB)"


def run_lickable_compare(app_slug: str, app_title: str) -> Tuple[bool, str]:
    media_root = SHOWCASE_ROOT / app_slug / "media"
    cmp_dir = media_root / "compare"
    if cmp_dir.exists():
        shutil.rmtree(cmp_dir)
    rc, out, err = run_cmd(
        [
            str(LICKABLE_SHIM),
            "compare",
            "--a",
            str(media_root / "without"),
            "--b",
            str(media_root / "with"),
            "--label-a",
            "Without Lickable",
            "--label-b",
            "With Lickable",
            "--title",
            f"{app_title} — Without vs. With Lickable",
            "--output",
            str(cmp_dir),
        ],
        cwd=REPO_ROOT,
        timeout=60,
    )
    return rc == 0, (out + err)[-500:]


def main() -> int:
    parser = argparse.ArgumentParser(description="Capture showcase screenshots, AX audits, and screencasts.")
    parser.add_argument("--app", choices=["roastlog", "spindle", "tripledger"], required=True)
    parser.add_argument("--simulator", default=DEFAULT_SIMULATOR)
    parser.add_argument("--mode", choices=["full", "compare", "stitch"], default="full")
    args = parser.parse_args()

    app_map = {"roastlog": "RoastLog", "spindle": "Spindle", "tripledger": "TripLedger"}
    app_name = app_map[args.app]
    app_root = SHOWCASE_ROOT / args.app

    if args.mode == "compare":
        ok, msg = run_lickable_compare(args.app, app_name)
        print(msg)
        return 0 if ok else 1

    if args.mode == "stitch":
        ok, msg = compose_side_by_side_video(
            left_mp4=app_root / "media" / "without" / "walkthrough.mp4",
            right_mp4=app_root / "media" / "with" / "walkthrough.mp4",
            out_mp4=app_root / "media" / "side-by-side.mp4",
            out_gif=app_root / "media" / "side-by-side.gif",
        )
        print(msg)
        return 0 if ok else 1

    set_clean_status_bar(args.simulator)
    try:
        res_without = capture_full_arm(
            app_slug=args.app,
            arm="without",
            app_dir=app_root / "without-lickable",
            xcodeproj=f"{app_name}.xcodeproj",
            scheme=app_name,
            out_dir=app_root / "media" / "without",
            simulator=args.simulator,
        )
        res_with = capture_full_arm(
            app_slug=args.app,
            arm="with",
            app_dir=app_root / "with-lickable",
            xcodeproj=f"{app_name}.xcodeproj",
            scheme=app_name,
            out_dir=app_root / "media" / "with",
            simulator=args.simulator,
        )
    finally:
        clear_status_bar(args.simulator)

    ok_cmp, cmp_msg = run_lickable_compare(args.app, app_name)
    ok_vid, vid_msg = compose_side_by_side_video(
        left_mp4=app_root / "media" / "without" / "walkthrough.mp4",
        right_mp4=app_root / "media" / "with" / "walkthrough.mp4",
        out_mp4=app_root / "media" / "side-by-side.mp4",
        out_gif=app_root / "media" / "side-by-side.gif",
    )

    meta_path = app_root / "run-metadata.json"
    meta = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}
    meta.setdefault("arms", {}).setdefault("without-lickable", {})["simulatorCapture"] = res_without
    meta.setdefault("arms", {}).setdefault("with-lickable", {})["simulatorCapture"] = res_with
    meta["mediaSummary"] = {
        "compareOK": ok_cmp,
        "videoOK": ok_vid,
        "videoDetail": vid_msg,
    }
    meta_path.write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")

    print(
        json.dumps(
            {
                "app": args.app,
                "withoutAX": res_without.get("axAudit"),
                "withAX": res_with.get("axAudit"),
                "compareOK": ok_cmp,
                "videoOK": ok_vid,
                "videoDetail": vid_msg,
            },
            indent=2,
        )
    )
    return 0 if (res_without.get("launched") and res_with.get("launched") and ok_cmp and ok_vid) else 1


if __name__ == "__main__":
    raise SystemExit(main())
