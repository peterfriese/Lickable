#!/usr/bin/env python3
"""
Capture publication-grade screenshots, live VoiceOver AX audits, synchronized
walkthrough MP4/GIFs, a 4-stage Studio Filmstrip, 3-way comparison strips, and
both a labeled and `--blind` Pepsi-Challenge HTML gallery for TapeNote.

Uses live FlowDeck AX tree queries to locate interactive controls dynamically
(rather than brittle hardcoded coordinates) across all 3 distinct UI designs.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

REPO_ROOT = Path(__file__).resolve().parents[2]
SHOWCASE_ROOT = REPO_ROOT / "showcase"
TAPENOTE_ROOT = SHOWCASE_ROOT / "tapenote"
LICKABLE_SHIM = REPO_ROOT / "skills" / "lickable" / "scripts" / "lickable"
DEFAULT_SIMULATOR = "iPhone 18 Pro"
APP_NAME = "TapeNote"


def run_cmd(cmd: List[str], cwd: Optional[Path] = None, timeout: int = 240) -> Tuple[int, str, str]:
    proc = subprocess.run(
        cmd,
        cwd=str(cwd) if cwd else None,
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    return proc.returncode, proc.stdout, proc.stderr


def set_clean_status_bar(simulator: str) -> None:
    run_cmd(
        [
            "flowdeck", "simulator", "status-bar", "override", "-S", simulator,
            "--time", "9:41", "--data-network", "wifi", "--wifi-mode", "active",
            "--wifi-bars", "3", "--cellular-mode", "active", "--cellular-bars", "4",
            "--battery-state", "charged", "--battery-level", "100",
        ],
        timeout=30,
    )


def clear_status_bar(simulator: str) -> None:
    run_cmd(["flowdeck", "simulator", "status-bar", "clear", "-S", simulator], timeout=30)


def reset_sim_ui(simulator: str, appearance: str = "light", content_size: str = "large") -> None:
    run_cmd(["flowdeck", "simulator", "appearance", "set", appearance, "-S", simulator], timeout=20)
    run_cmd(["flowdeck", "simulator", "content-size", "set", content_size, "-S", simulator], timeout=20)


def launch_clean(app_dir: Path, simulator: str) -> Tuple[bool, str]:
    run_cmd(["flowdeck", "simulator", "button", "home", "-S", simulator], timeout=15)
    time.sleep(0.6)
    rc, out, err = run_cmd(
        ["flowdeck", "run", "-w", str(app_dir / f"{APP_NAME}.xcodeproj"), "-s", APP_NAME, "-S", simulator, "--json"],
        cwd=app_dir,
        timeout=240,
    )
    launched = rc == 0 and ('"success":true' in out or '"success": true' in out)
    time.sleep(1.8)
    return launched, (out + err)[-600:]


def snap(simulator: str, out_png: Optional[Path] = None, dump_tree_to: Optional[Path] = None) -> Optional[Dict[str, Any]]:
    cmd = ["flowdeck", "ui", "simulator", "screen", "-S", simulator, "--json"]
    if out_png is not None:
        cmd.extend(["--screenshot", "-o", str(out_png)])
    rc, out, _ = run_cmd(cmd, timeout=30)
    if rc == 0 and out.strip():
        if dump_tree_to:
            dump_tree_to.write_text(out, encoding="utf-8")
        try:
            return json.loads(out)
        except Exception:
            return None
    return None


def iter_ax_nodes(node: Any):
    if isinstance(node, list):
        for child in node:
            yield from iter_ax_nodes(child)
    elif isinstance(node, dict):
        yield node
        for key in ("accessibility", "tree", "children", "elements", "subviews", "nodes"):
            if key in node:
                yield from iter_ax_nodes(node[key])


def find_node_center(
    tree: Optional[Dict[str, Any]],
    keywords: List[str],
    preferred_roles: Optional[List[str]] = None,
    min_y: float = 40.0,
    max_y: float = 870.0,
) -> Optional[Tuple[int, int]]:
    if not tree:
        return None
    scored: List[Tuple[int, float, float]] = []
    kw_lower = [k.lower() for k in keywords]
    pref_roles = set(r.lower() for r in (preferred_roles or []))

    for node in iter_ax_nodes(tree):
        frame = node.get("frame")
        if not isinstance(frame, dict):
            continue
        x = frame.get("x")
        y = frame.get("y")
        w = frame.get("width")
        h = frame.get("height")
        if not all(isinstance(v, (int, float)) for v in (x, y, w, h)):
            continue
        if w <= 2 or h <= 2:
            continue
        cx = x + w / 2.0
        cy = y + h / 2.0
        if cy < min_y or cy > max_y:
            continue

        label = " ".join(
            str(node.get(k) or "") for k in ("label", "AXLabel", "title", "value", "identifier", "hint")
        ).lower()
        role = str(node.get("role") or node.get("type") or node.get("elementType") or "").lower()

        match_score = 0
        for idx, kw in enumerate(kw_lower):
            if kw in label:
                match_score += (len(kw_lower) - idx) * 10
        if match_score == 0:
            continue
        if pref_roles and role in pref_roles:
            match_score += 5
        scored.append((match_score, cx, cy))

    if not scored:
        return None
    scored.sort(key=lambda item: item[0], reverse=True)
    _, cx, cy = scored[0]
    return int(round(cx)), int(round(cy))


def tap_point(simulator: str, x: int, y: int, wait: float = 1.0) -> None:
    run_cmd(["flowdeck", "ui", "simulator", "tap", "--point", f"{x},{y}", "-S", simulator, "--no-screen"], timeout=20)
    time.sleep(wait)


def tap_by_keywords(
    simulator: str,
    keywords: List[str],
    preferred_roles: Optional[List[str]] = None,
    fallback: Optional[Tuple[int, int]] = None,
    wait: float = 1.2,
    min_y: float = 40.0,
) -> bool:
    tree = snap(simulator)
    pt = find_node_center(tree, keywords, preferred_roles=preferred_roles, min_y=min_y)
    if pt is None:
        pt = fallback
    if pt is None:
        return False
    tap_point(simulator, pt[0], pt[1], wait=wait)
    return True


def audit_ax_tree(tree_obj: Any, min_touch_pt: float = 44.0) -> Dict[str, Any]:
    interactive_exact = {"button", "link", "switch", "toggle", "tab", "slider"}
    sf_symbol_pattern = re.compile(r"^[a-z0-9]+(\.[a-z0-9]+)+$")

    total_interactive = 0
    unlabelled: List[Dict[str, Any]] = []
    undersized: List[Dict[str, Any]] = []

    for node in iter_ax_nodes(tree_obj):
        role = str(node.get("role") or node.get("type") or node.get("elementType") or "").lower().strip()
        traits = " ".join(str(t).lower() for t in (node.get("traits") or []))
        is_interactive = (role in interactive_exact) or ("button" in traits and role != "tabgroup")
        if not is_interactive:
            continue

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


def capture_stage(stage_slug: str, app_dir: Path, out_dir: Path, simulator: str) -> Dict[str, Any]:
    out_dir.mkdir(parents=True, exist_ok=True)
    for old in out_dir.glob("*.png"):
        old.unlink()

    reset_sim_ui(simulator, "light", "large")
    time.sleep(0.5)
    launched, detail = launch_clean(app_dir, simulator)
    if not launched:
        return {"launched": False, "error": detail}

    captured: Dict[str, str] = {}
    ax_audit: Dict[str, Any] = {}

    for idx, (fname, app_mode, sz) in enumerate([
        ("01-home-light.png", "light", "large"),
        ("02-home-dark.png", "dark", "large"),
        ("03-home-ax3.png", "light", "accessibility-extra-large"),
    ]):
        reset_sim_ui(simulator, app_mode, sz)
        time.sleep(1.0)
        png = out_dir / fname
        tree_file = (out_dir / "ax-tree.json") if idx == 0 else None
        tree = snap(simulator, png, dump_tree_to=tree_file)
        if png.exists():
            captured[fname] = str(png)
            if idx == 0 and tree is not None:
                ax_audit = audit_ax_tree(tree)

    # Interactive walkthrough + secondary screens
    reset_sim_ui(simulator, "light", "large")
    time.sleep(0.6)
    launch_clean(app_dir, simulator)

    mp4_path = out_dir / "walkthrough.mp4"
    stop_file = Path(f"/tmp/flowdeck-stop-tapenote-{stage_slug}-{os.getpid()}")
    stop_file.unlink(missing_ok=True)
    mp4_path.unlink(missing_ok=True)

    rec_proc = subprocess.Popen(
        [
            "flowdeck", "simulator", "record", "-S", simulator,
            "--output-file", str(mp4_path), "--stop-file", str(stop_file), "--codec", "h264",
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )

    try:
        time.sleep(1.1)
        # 1. Scroll library slightly and back
        run_cmd(["flowdeck", "ui", "simulator", "scroll", "down", "-S", simulator, "--no-screen"], timeout=20)
        time.sleep(0.9)
        run_cmd(["flowdeck", "ui", "simulator", "scroll", "up", "-S", simulator, "--no-screen"], timeout=20)
        time.sleep(0.9)

        # 2. Open "Shibuya Rain Underpass" detail screen
        tap_by_keywords(simulator, ["shibuya rain underpass", "shibuya"], fallback=(200, 380), wait=1.5)
        p_detail_l = out_dir / "04-detail-light.png"
        snap(simulator, p_detail_l)
        if p_detail_l.exists():
            captured["04-detail-light.png"] = str(p_detail_l)

        # Toggle play briefly in detail to show live playback/waveform animation in video
        tap_by_keywords(simulator, ["play", "pause"], preferred_roles=["button"], wait=1.4, min_y=120.0)

        # Switch detail to dark mode briefly for crisp dark detail screenshot
        reset_sim_ui(simulator, "dark", "large")
        time.sleep(0.9)
        p_detail_d = out_dir / "05-detail-dark.png"
        snap(simulator, p_detail_d)
        if p_detail_d.exists():
            captured["05-detail-dark.png"] = str(p_detail_d)
        reset_sim_ui(simulator, "light", "large")
        time.sleep(0.8)

        # 3. Open Trim & Edit sheet from detail
        trim_fallback = (318, 84) if stage_slug == "01-unassisted-redesign" else ((362, 84) if stage_slug == "02-lickable-makeover" else (160, 392))
        opened_trim = tap_by_keywords(
            simulator, ["trim & edit", "trim", "edit recording", "edit", "crop", "scissors"],
            preferred_roles=["button"], fallback=trim_fallback, wait=1.5
        )
        if opened_trim:
            p_trim = out_dir / "06-trim-sheet-light.png"
            snap(simulator, p_trim)
            if p_trim.exists():
                captured["06-trim-sheet-light.png"] = str(p_trim)
            if not tap_by_keywords(simulator, ["cancel", "close", "dismiss"], preferred_roles=["button"], wait=1.0):
                run_cmd(["flowdeck", "ui", "simulator", "swipe", "--from", "201,140", "--to", "201,780", "-S", simulator, "--no-screen"], timeout=20)
                time.sleep(1.0)

        # 4. Return to Library via top-left Back button
        tap_point(simulator, 36, 84, wait=1.3)

        # 5. Open Record sheet from Home
        rec_fallback = (359, 805) if stage_slug == "01-unassisted-redesign" else ((357, 809) if stage_slug == "02-lickable-makeover" else (348, 722))
        opened_rec = tap_by_keywords(
            simulator, ["new recording", "record new field tape", "record", "mic"],
            preferred_roles=["button"], fallback=rec_fallback, wait=1.5, min_y=600.0
        )
        if opened_rec:
            time.sleep(1.3)
            p_rec = out_dir / "07-record-sheet-light.png"
            snap(simulator, p_rec)
            if p_rec.exists():
                captured["07-record-sheet-light.png"] = str(p_rec)
            time.sleep(0.8)
    finally:
        stop_file.write_text("stop\n", encoding="utf-8")
        try:
            rec_proc.wait(timeout=20)
        except subprocess.TimeoutExpired:
            rec_proc.terminate()
            rec_proc.wait(timeout=10)
        stop_file.unlink(missing_ok=True)
        reset_sim_ui(simulator, "light", "large")

    return {
        "launched": True,
        "screenshots": captured,
        "walkthroughMP4": str(mp4_path) if mp4_path.exists() else None,
        "axAudit": ax_audit,
    }


def find_iphone_18_pro_bezel(finish: str = "Silver") -> Optional[Path]:
    """Locate an installed iPhone 18 Pro device bezel (RocketSim capture bundle)."""
    base = Path("/Applications/RocketSim.app/Contents/Resources/SimulatorCapturing_SimulatorCapturing.bundle/Contents/Resources")
    candidates = [
        base / f"iPhone 18 Pro - {finish}.heic",
        base / "iPhone 18 Pro - Silver.heic",
        base / "iPhone 18 Pro - Black.heic",
    ]
    for c in candidates:
        if c.exists():
            return c
    return None


def render_multi_panel_strip(
    panels: List[Tuple[str, Path, Tuple[float, float, float]]],
    out_png: Path,
    title: str = "",
    bezel_finish: str = "Silver",
    highlight_last: bool = True,
) -> bool:
    """Render an N-column Apple-studio showcase strip framed in iPhone 18 Pro bezels via CoreGraphics."""
    valid = [(lbl, p, c) for (lbl, p, c) in panels if p.exists()]
    if len(valid) < 2:
        return False

    bezel_path = find_iphone_18_pro_bezel(bezel_finish)
    swift_items = ",\n".join(
        f'({json.dumps(lbl, ensure_ascii=False)}, {json.dumps(str(p), ensure_ascii=False)}, ({c[0]}, {c[1]}, {c[2]}))'
        for lbl, p, c in valid
    )
    bezel_literal = json.dumps(str(bezel_path), ensure_ascii=False) if bezel_path else "nil"
    highlight_literal = "true" if highlight_last else "false"
    swift_code = f"""
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let items: [(String, String, (CGFloat, CGFloat, CGFloat))] = [
{swift_items}
]
let bezelPath: String? = {bezel_literal}
let highlightLast: Bool = {highlight_literal}

var images: [(String, CGImage, (CGFloat, CGFloat, CGFloat))] = []
for (label, path, col) in items {{
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else {{ continue }}
    images.append((label, img, col))
}}
guard !images.isEmpty else {{ exit(1) }}

var bezelImage: CGImage? = nil
if let bp = bezelPath,
   let bSrc = CGImageSourceCreateWithURL(URL(fileURLWithPath: bp) as CFURL, nil) {{
    bezelImage = CGImageSourceCreateImageAtIndex(bSrc, 0, nil)
}}

// iPhone 18 Pro bezel geometry: 1350x2760 outer, 1206x2622 screen cutout at (72, 69) — exact 3x of 402x874
let screenH: CGFloat = 874
let screenW: CGFloat = 402
let bezelScale: CGFloat = 1.0 / 3.0
let frameW: CGFloat = bezelImage != nil ? round(1350.0 * bezelScale) : (screenW + 32)
let frameH: CGFloat = bezelImage != nil ? round(2760.0 * bezelScale) : (screenH + 32)
let screenOffsetX: CGFloat = bezelImage != nil ? round(72.0 * bezelScale) : 16
let screenOffsetY: CGFloat = bezelImage != nil ? round(69.0 * bezelScale) : 16

let gap: CGFloat = 44
let padX: CGFloat = 60
let padTop: CGFloat = 44
let labelAreaH: CGFloat = 48
let padBottom: CGFloat = 56

let totalW = Int(padX * 2 + frameW * CGFloat(images.count) + gap * CGFloat(max(0, images.count - 1)))
let totalH = Int(padTop + labelAreaH + frameH + padBottom)

let cs = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: nil, width: totalW, height: totalH, bitsPerComponent: 8, bytesPerRow: 0,
    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {{ exit(2) }}

// Quiet Apple-studio warm stone surface (#F2F2F5 -> #E8E8ED) — zero blue-slate dashboard tint
let gradColors = [
    CGColor(red: 0.953, green: 0.953, blue: 0.961, alpha: 1.0),
    CGColor(red: 0.910, green: 0.912, blue: 0.925, alpha: 1.0),
] as CFArray
if let grad = CGGradient(colorsSpace: cs, colors: gradColors, locations: [0.0, 1.0]) {{
    ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: CGFloat(totalH)), end: CGPoint(x: 0, y: 0), options: [])
}} else {{
    ctx.setFillColor(CGColor(red: 0.945, green: 0.945, blue: 0.955, alpha: 1.0))
    ctx.fill(CGRect(x: 0, y: 0, width: totalW, height: totalH))
}}

func drawLabel(_ text: String, size: CGFloat, semibold: Bool, centerX: CGFloat, baselineY: CGFloat, color: CGColor, accentDot: CGColor? = nil) {{
    let base = CTFontCreateUIFontForLanguage(.system, size, nil) ?? CTFontCreateWithName("HelveticaNeue" as CFString, size, nil)
    let font = semibold ? (CTFontCreateCopyWithSymbolicTraits(base, size, nil, .boldTrait, .boldTrait) ?? base) : base
    let attrs: [CFString: Any] = [
        kCTFontAttributeName: font,
        kCTForegroundColorAttributeName: color,
        kCTKernAttributeName: -0.35 as CFNumber,
    ]
    let attr = CFAttributedStringCreate(nil, text as CFString, attrs as CFDictionary)!
    let line = CTLineCreateWithAttributedString(attr)
    let bounds = CTLineGetBoundsWithOptions(line, [])
    let dotSize: CGFloat = accentDot != nil ? 9.0 : 0.0
    let dotGap: CGFloat = accentDot != nil ? 10.0 : 0.0
    let totalWidth = dotSize + dotGap + bounds.width
    let startX = centerX - totalWidth / 2.0

    if let dotColor = accentDot {{
        let dotRect = CGRect(
            x: startX,
            y: baselineY + (bounds.height - dotSize) / 2.0 - 1.0,
            width: dotSize,
            height: dotSize
        )
        ctx.setFillColor(dotColor)
        ctx.fillEllipse(in: dotRect)
    }}

    ctx.textPosition = CGPoint(x: startX + dotSize + dotGap, y: baselineY - bounds.minY)
    CTLineDraw(line, ctx)
}}

let mutedInk = CGColor(red: 0.412, green: 0.416, blue: 0.443, alpha: 1.0)    // #696A71
let primaryInk = CGColor(red: 0.114, green: 0.114, blue: 0.122, alpha: 1.0)  // #1D1D1F Apple Space Black
let vermilionDot = CGColor(red: 0.780, green: 0.196, blue: 0.133, alpha: 1.0) // #C73222 Braun Vermilion

var cursorX = padX
for i in 0..<images.count {{
    let (label, img, _) = images[i]
    let isHero = highlightLast && (i == images.count - 1)
    let frameRect = CGRect(x: cursorX, y: padBottom, width: frameW, height: frameH)
    let screenRect = CGRect(x: frameRect.minX + screenOffsetX, y: frameRect.minY + screenOffsetY, width: screenW, height: screenH)

    // Quiet Apple-style editorial caption above each device (zero traffic-light pills)
    drawLabel(
        label,
        size: isHero ? 21 : 20,
        semibold: isHero,
        centerX: frameRect.midX,
        baselineY: frameRect.maxY + 24,
        color: isHero ? primaryInk : mutedInk,
        accentDot: isHero ? vermilionDot : nil
    )

    // Layered studio drop shadow behind device (soft ambient + tight contact edge)
    let shadowRect = frameRect.insetBy(dx: 7, dy: 5)
    let shadowPath = CGPath(roundedRect: shadowRect, cornerWidth: 68, cornerHeight: 68, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 36, color: CGColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 0.22))
    ctx.setFillColor(CGColor(red: 0.10, green: 0.10, blue: 0.11, alpha: 1.0))
    ctx.addPath(shadowPath)
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: CGColor(red: 0.08, green: 0.09, blue: 0.12, alpha: 0.14))
    ctx.setFillColor(CGColor(red: 0.10, green: 0.10, blue: 0.11, alpha: 1.0))
    ctx.addPath(shadowPath)
    ctx.fillPath()
    ctx.restoreGState()

    // Clipped screenshot inside display cutout (56pt corner radius sits cleanly behind bezel inner edge)
    ctx.saveGState()
    let clipPath = CGPath(roundedRect: screenRect, cornerWidth: 56, cornerHeight: 56, transform: nil)
    ctx.addPath(clipPath)
    ctx.clip()
    ctx.interpolationQuality = .high
    ctx.draw(img, in: screenRect)
    ctx.restoreGState()

    // Composite authentic iPhone 18 Pro bezel + Dynamic Island on top
    if let bezel = bezelImage {{
        ctx.saveGState()
        ctx.interpolationQuality = .high
        ctx.draw(bezel, in: frameRect)
        ctx.restoreGState()
    }} else {{
        let outerPath = CGPath(roundedRect: frameRect, cornerWidth: 68, cornerHeight: 68, transform: nil)
        ctx.setStrokeColor(CGColor(red: 0.22, green: 0.22, blue: 0.24, alpha: 0.9))
        ctx.setLineWidth(4)
        ctx.addPath(outerPath)
        ctx.strokePath()
        let diW: CGFloat = 120
        let diH: CGFloat = 35
        let diRect = CGRect(x: screenRect.midX - diW / 2, y: screenRect.maxY - 12 - diH, width: diW, height: diH)
        let diPath = CGPath(roundedRect: diRect, cornerWidth: diH / 2, cornerHeight: diH / 2, transform: nil)
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        ctx.addPath(diPath)
        ctx.fillPath()
    }}

    cursorX += frameW + gap
}}

guard let outImg = ctx.makeImage(),
      let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: {json.dumps(str(out_png), ensure_ascii=False)}) as CFURL, UTType.png.identifier as CFString, 1, nil)
else {{ exit(3) }}
CGImageDestinationAddImage(dest, outImg, nil)
if !CGImageDestinationFinalize(dest) {{ exit(4) }}
"""
    proc = subprocess.run(["swift", "-"], input=swift_code, capture_output=True, text=True, timeout=60)
    return proc.returncode == 0 and out_png.exists()


def compose_side_by_side_video(
    left_mp4: Path,
    right_mp4: Path,
    out_mp4: Path,
    out_gif: Path,
    title_left: str,
    title_right: str,
) -> Tuple[bool, str]:
    if not left_mp4.exists() or not right_mp4.exists():
        return False, "Missing left or right MP4"
    # Reuse proven side-by-side helper from capture_showcase_media.py
    import sys
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import capture_showcase_media as csm  # type: ignore
    return csm.compose_side_by_side_video(left_mp4, right_mp4, out_mp4, out_gif, title_left, title_right)


def main() -> int:
    parser = argparse.ArgumentParser(description="Capture TapeNote Makeover media, filmstrip, and blind gallery.")
    parser.add_argument("--simulator", default=DEFAULT_SIMULATOR)
    parser.add_argument("--skip-capture", action="store_true")
    args = parser.parse_args()

    media_root = TAPENOTE_ROOT / "media"
    stage_results: Dict[str, Any] = {}

    if not args.skip_capture:
        set_clean_status_bar(args.simulator)
        try:
            for slug in ("00-sloppy", "01-unassisted-redesign", "02-lickable-makeover"):
                app_dir = TAPENOTE_ROOT / slug
                if not app_dir.exists():
                    continue
                stage_results[slug] = capture_stage(slug, app_dir, media_root / slug, args.simulator)
        finally:
            clear_status_bar(args.simulator)

    # 1. Generate Blind Pepsi-Challenge gallery (Unassisted vs Lickable)
    blind_dir = media_root / "blind-pepsi-challenge"
    if blind_dir.exists():
        shutil.rmtree(blind_dir)
    rc_b, out_b, err_b = run_cmd(
        [
            str(LICKABLE_SHIM), "compare",
            "--a", str(media_root / "01-unassisted-redesign"),
            "--b", str(media_root / "02-lickable-makeover"),
            "--label-a", "Unassisted Redesign",
            "--label-b", "Lickable Makeover",
            "--title", "TapeNote Makeover — Blind Pepsi Challenge",
            "--output", str(blind_dir),
            "--blind",
            "--seed", "2026",
        ],
        cwd=REPO_ROOT,
        timeout=90,
    )

    # 2. Generate Labeled Sloppy vs Lickable gallery
    svl_dir = media_root / "sloppy-vs-lickable-compare"
    if svl_dir.exists():
        shutil.rmtree(svl_dir)
    rc_s, out_s, err_s = run_cmd(
        [
            str(LICKABLE_SHIM), "compare",
            "--a", str(media_root / "00-sloppy"),
            "--b", str(media_root / "02-lickable-makeover"),
            "--label-a", "00 Sloppy Baseline",
            "--label-b", "02 Lickable Makeover",
            "--title", "TapeNote — Sloppy Baseline vs. Lickable Makeover",
            "--output", str(svl_dir),
        ],
        cwd=REPO_ROOT,
        timeout=90,
    )

    # 3. Render 4-Stage Studio Filmstrip (Light)
    film_root = media_root / "filmstrip"
    film_light_ok = render_multi_panel_strip(
        [
            ("Sloppy Baseline", media_root / "00-sloppy" / "01-home-light.png", (0.78, 0.22, 0.29)),
            ("Phase 1 · Distill", film_root / "phase1-distill" / "01-home-light.png", (0.85, 0.47, 0.02)),
            ("Phase 2 · Materials & AX", film_root / "phase2-materials-ax" / "01-home-light.png", (0.15, 0.39, 0.92)),
            ("With Lickable", media_root / "02-lickable-makeover" / "01-home-light.png", (0.06, 0.72, 0.51)),
        ],
        media_root / "tapenote-filmstrip-framed.png",
        "",
    )

    # 4. Render 3-Way Comparison Strips (Home Light, Detail Light, AX3)
    three_home_ok = render_multi_panel_strip(
        [
            ("Sloppy Baseline", media_root / "00-sloppy" / "01-home-light.png", (0.78, 0.22, 0.29)),
            ("Unassisted Redesign", media_root / "01-unassisted-redesign" / "01-home-light.png", (0.15, 0.39, 0.92)),
            ("With Lickable", media_root / "02-lickable-makeover" / "01-home-light.png", (0.06, 0.72, 0.51)),
        ],
        media_root / "tapenote-home-framed.png",
        "",
    )
    three_detail_ok = render_multi_panel_strip(
        [
            ("Sloppy Baseline", media_root / "00-sloppy" / "04-detail-light.png", (0.78, 0.22, 0.29)),
            ("Unassisted Redesign", media_root / "01-unassisted-redesign" / "04-detail-light.png", (0.15, 0.39, 0.92)),
            ("With Lickable", media_root / "02-lickable-makeover" / "04-detail-light.png", (0.06, 0.72, 0.51)),
        ],
        media_root / "tapenote-detail-framed.png",
        "",
    )
    three_ax3_ok = render_multi_panel_strip(
        [
            ("Sloppy Baseline", media_root / "00-sloppy" / "03-home-ax3.png", (0.78, 0.22, 0.29)),
            ("Unassisted Redesign", media_root / "01-unassisted-redesign" / "03-home-ax3.png", (0.15, 0.39, 0.92)),
            ("With Lickable", media_root / "02-lickable-makeover" / "03-home-ax3.png", (0.06, 0.72, 0.51)),
        ],
        media_root / "tapenote-ax3-framed.png",
        "",
    )

    # 5. Side-by-side MP4 + GIF walkthroughs
    vid1_ok, vid1_msg = compose_side_by_side_video(
        media_root / "00-sloppy" / "walkthrough.mp4",
        media_root / "02-lickable-makeover" / "walkthrough.mp4",
        media_root / "sloppy-vs-lickable.mp4",
        media_root / "sloppy-vs-lickable.gif",
        "00 · Sloppy Baseline",
        "02 · Lickable Makeover",
    )
    vid2_ok, vid2_msg = compose_side_by_side_video(
        media_root / "01-unassisted-redesign" / "walkthrough.mp4",
        media_root / "02-lickable-makeover" / "walkthrough.mp4",
        media_root / "unassisted-vs-lickable.mp4",
        media_root / "unassisted-vs-lickable.gif",
        "01 · Unassisted Redesign",
        "02 · Lickable Makeover",
    )

    # Save metadata
    meta_path = TAPENOTE_ROOT / "run-metadata.json"
    meta = json.loads(meta_path.read_text(encoding="utf-8")) if meta_path.exists() else {}
    for slug, res in stage_results.items():
        meta.setdefault("stages", {}).setdefault(slug, {})["simulatorCapture"] = res
    meta["mediaSummary"] = {
        "blindCompareOK": rc_b == 0,
        "sloppyVsLickableCompareOK": rc_s == 0,
        "filmstripLightOK": film_light_ok,
        "threeWayHomeOK": three_home_ok,
        "threeWayDetailOK": three_detail_ok,
        "threeWayAX3OK": three_ax3_ok,
        "sloppyVsLickableVideoOK": vid1_ok,
        "sloppyVsLickableVideoDetail": vid1_msg,
        "unassistedVsLickableVideoOK": vid2_ok,
        "unassistedVsLickableVideoDetail": vid2_msg,
    }
    meta_path.write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")

    print(json.dumps({
        "axAudits": {k: v.get("axAudit") for k, v in stage_results.items()},
        "mediaSummary": meta["mediaSummary"],
    }, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
