import Foundation
import LickableCore

public struct BlindSlideAssignment: Sendable, Equatable, Codable {
    public let stateName: String
    public let candidateXIsA: Bool
    public let candidateXLabel: String
    public let candidateYLabel: String
}

public struct BlindAnswerKey: Sendable, Equatable, Codable {
    public let title: String
    public let seed: Int
    public let labelA: String
    public let labelB: String
    public let assignments: [BlindSlideAssignment]
}

public struct ComparisonBundle: Sendable, Equatable, Codable {
    public let title: String
    public let labelA: String
    public let labelB: String
    public let outputDirectory: String
    public let htmlGalleryPath: String
    public let markdownSummaryPath: String
    public let sheets: [ContactSheetResult]
    public let blindMode: Bool
    public let blindAnswerKeyPath: String?

    public init(
        title: String,
        labelA: String,
        labelB: String,
        outputDirectory: String,
        htmlGalleryPath: String,
        markdownSummaryPath: String,
        sheets: [ContactSheetResult],
        blindMode: Bool = false,
        blindAnswerKeyPath: String? = nil
    ) {
        self.title = title
        self.labelA = labelA
        self.labelB = labelB
        self.outputDirectory = outputDirectory
        self.htmlGalleryPath = htmlGalleryPath
        self.markdownSummaryPath = markdownSummaryPath
        self.sheets = sheets
        self.blindMode = blindMode
        self.blindAnswerKeyPath = blindAnswerKeyPath
    }
}

public enum ReviewGalleryGenerator {
    public static func generateBundle(
        pairs: [ComparisonPair],
        title: String,
        labelA: String,
        labelB: String,
        outputDirectory: String,
        embedImages: Bool = true,
        blind: Bool = false,
        blindSeed: Int? = nil
    ) throws -> ComparisonBundle {
        let outURL = URL(fileURLWithPath: outputDirectory).standardizedFileURL
        try FileManager.default.createDirectory(at: outURL, withIntermediateDirectories: true)

        let effectiveSeed = blindSeed ?? Int.random(in: 1...999_999)
        var rngState = UInt64(bitPattern: Int64(effectiveSeed)) &* 6364136223846793005 &+ 1442695040888963407
        func nextBool() -> Bool {
            rngState = rngState &* 6364136223846793005 &+ 1442695040888963407
            return ((rngState >> 33) & 1) == 0
        }

        var sheets: [ContactSheetResult] = []
        var assignments: [BlindSlideAssignment] = []

        for (idx, pair) in pairs.enumerated() {
            let slug = slugify(pair.stateName)
            let pngPath = outURL.appendingPathComponent("compare-\(String(format: "%02d", idx + 1))-\(slug).png").path
            let xIsA = blind ? nextBool() : true
            let orderedPair = xIsA
                ? pair
                : ComparisonPair(stateName: pair.stateName, pathA: pair.pathB, pathB: pair.pathA)
            let leftLabel = blind ? "Candidate X" : labelA
            let rightLabel = blind ? "Candidate Y" : labelB

            let sheet = try ContactSheetCompositor.renderPair(
                orderedPair,
                labelA: leftLabel,
                labelB: rightLabel,
                outputPath: pngPath
            )
            sheets.append(sheet)
            if blind {
                assignments.append(BlindSlideAssignment(
                    stateName: pair.stateName,
                    candidateXIsA: xIsA,
                    candidateXLabel: xIsA ? labelA : labelB,
                    candidateYLabel: xIsA ? labelB : labelA
                ))
            }
        }

        var answerKeyPath: String? = nil
        if blind {
            let key = BlindAnswerKey(
                title: title,
                seed: effectiveSeed,
                labelA: labelA,
                labelB: labelB,
                assignments: assignments
            )
            let keyURL = outURL.appendingPathComponent("blind-answer-key.json")
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(key)
            try data.write(to: keyURL, options: .atomic)
            answerKeyPath = keyURL.path
        }

        let htmlPath = outURL.appendingPathComponent("review-gallery.html").path
        let html = buildHTML(
            title: title,
            labelA: labelA,
            labelB: labelB,
            sheets: sheets,
            assignments: assignments,
            embedImages: embedImages,
            blind: blind
        )
        try html.write(toFile: htmlPath, atomically: true, encoding: .utf8)

        let mdPath = outURL.appendingPathComponent("comparison-summary.md").path
        let markdown = buildMarkdown(
            title: title,
            labelA: labelA,
            labelB: labelB,
            sheets: sheets,
            htmlGalleryPath: htmlPath,
            blind: blind
        )
        try markdown.write(toFile: mdPath, atomically: true, encoding: .utf8)

        return ComparisonBundle(
            title: title,
            labelA: labelA,
            labelB: labelB,
            outputDirectory: outURL.path,
            htmlGalleryPath: htmlPath,
            markdownSummaryPath: mdPath,
            sheets: sheets,
            blindMode: blind,
            blindAnswerKeyPath: answerKeyPath
        )
    }

    private static func buildMarkdown(
        title: String,
        labelA: String,
        labelB: String,
        sheets: [ContactSheetResult],
        htmlGalleryPath: String,
        blind: Bool
    ) -> String {
        var lines: [String] = []
        lines.append("# \(title)")
        lines.append("")
        if blind {
            lines.append("- **Mode:** Blind Pepsi Challenge (`Candidate X` vs. `Candidate Y`, per-screen randomized)")
            lines.append("- **Answer Key:** `blind-answer-key.json`")
        } else {
            lines.append("- **Variant A:** \(labelA)")
            lines.append("- **Variant B:** \(labelB)")
        }
        lines.append("- **Interactive Gallery:** `\(URL(fileURLWithPath: htmlGalleryPath).lastPathComponent)`")
        lines.append("")
        lines.append("## Contact Sheets")
        lines.append("")
        for sheet in sheets {
            let pngName = URL(fileURLWithPath: sheet.outputPNGPath).lastPathComponent
            lines.append("### \(sheet.stateName)")
            let alt = blind ? "\(sheet.stateName) — Candidate X vs Candidate Y" : "\(sheet.stateName) — \(labelA) vs \(labelB)"
            lines.append("![\(alt)](\(pngName))")
            lines.append("")
        }
        lines.append("## Cupertino Craft Tradeoff Rubric")
        lines.append("")
        lines.append("| Pillar | Winner | Notes |")
        lines.append("| :--- | :---: | :--- |")
        lines.append("| Clarity & Contrast | — | |")
        lines.append("| Deference & Restraint | — | |")
        lines.append("| Materials & Liquid Glass | — | |")
        lines.append("| Direct Manipulation & Feel | — | |")
        lines.append("| Adaptivity & Continuity | — | |")
        lines.append("| Accessibility & AX Scaling | — | |")
        lines.append("| Signature Moment & Soul | — | |")
        lines.append("")
        return lines.joined(separator: "\n")
    }

    private static func buildHTML(
        title: String,
        labelA: String,
        labelB: String,
        sheets: [ContactSheetResult],
        assignments: [BlindSlideAssignment],
        embedImages: Bool,
        blind: Bool
    ) -> String {
        let safeTitle = htmlEscape(title)
        let safeA = htmlEscape(labelA)
        let safeB = htmlEscape(labelB)

        var slideEntries: [String] = []
        for (idx, sheet) in sheets.enumerated() {
            let srcLeft = imageSource(path: sheet.pathA, embed: embedImages)
            let srcRight = imageSource(path: sheet.pathB, embed: embedImages)
            let srcComposite = imageSource(path: sheet.outputPNGPath, embed: embedImages)
            let xIsA = (blind && idx < assignments.count) ? assignments[idx].candidateXIsA : true
            let jsonObj: [String: Any] = [
                "state": sheet.stateName,
                "a": srcLeft,
                "b": srcRight,
                "composite": srcComposite,
                "xIsA": xIsA,
            ]
            if let data = try? JSONSerialization.data(withJSONObject: jsonObj, options: [.withoutEscapingSlashes]),
               let str = String(data: data, encoding: .utf8) {
                slideEntries.append(str)
            }
        }
        let slidesJSON = "[\(slideEntries.joined(separator: ","))]"
        let headerBadgesHTML = blind
            ? """
              <span class="badge blind-pill">Blind Pepsi Challenge</span>
              <span class="badge neutral">Candidate X</span>
              <span class="badge neutral">Candidate Y</span>
              """
            : """
              <span class="badge a">A — \(safeA)</span>
              <span class="badge b">B — \(safeB)</span>
              """
        let shortcutHint = blind
            ? "Shortcuts: <strong>X</strong> / <strong>Y</strong> / <strong>Space</strong> (flip) &middot; <strong>1</strong>=X &middot; <strong>2</strong>=Tie &middot; <strong>3</strong>=Y"
            : "Shortcuts: <strong>A</strong> / <strong>B</strong> / <strong>Space</strong> (flip)"

        return """
        <!doctype html>
        <html lang="en">
        <head>
          <meta charset="utf-8" />
          <meta name="viewport" content="width=device-width, initial-scale=1" />
          <title>\(safeTitle) — Lickable A/B Review</title>
          <style>
            :root {
              color-scheme: dark;
              --bg: #0b0d12;
              --surface: #141821;
              --surface-2: #1b2130;
              --border: rgba(255,255,255,0.12);
              --text: #f5f7fb;
              --muted: #98a2b3;
              --a: #2563eb;
              --b: #10b981;
              --neutral: #334155;
              --amber: #d97706;
            }
            * { box-sizing: border-box; }
            body {
              margin: 0; font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
              background: var(--bg); color: var(--text); padding: 24px;
            }
            header {
              display: flex; flex-wrap: wrap; gap: 16px; align-items: center; justify-content: space-between;
              border-bottom: 1px solid var(--border); padding-bottom: 16px; margin-bottom: 20px;
            }
            h1 { font-size: 20px; margin: 0; font-weight: 600; }
            .badges { display: flex; flex-wrap: wrap; gap: 10px; font-size: 13px; }
            .badge { padding: 4px 12px; border-radius: 999px; font-weight: 600; }
            .badge.a { background: var(--a); }
            .badge.b { background: var(--b); }
            .badge.neutral { background: var(--neutral); }
            .badge.blind-pill { background: rgba(217,119,6,0.22); color: #fbbf24; border: 1px solid rgba(251,191,36,0.35); }
            .toolbar { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-bottom: 20px; }
            .tabs, .modes { display: flex; flex-wrap: wrap; gap: 6px; background: var(--surface); padding: 4px; border-radius: 10px; border: 1px solid var(--border); }
            button {
              background: transparent; color: var(--muted); border: 0; padding: 8px 14px;
              border-radius: 7px; font-size: 13px; font-weight: 500; cursor: pointer;
            }
            button.active { background: rgba(255,255,255,0.14); color: var(--text); }
            button.voted::after { content: " ✓"; color: #34d399; font-weight: 700; }
            .stage {
              background: var(--surface); border: 1px solid var(--border); border-radius: 16px;
              padding: 20px; display: flex; justify-content: center; align-items: center; min-height: 420px;
            }
            .side-by-side { display: grid; grid-template-columns: 1fr 1fr; gap: 20px; width: 100%; max-width: 1100px; }
            .panel { display: flex; flex-direction: column; gap: 8px; align-items: center; }
            .panel img { max-width: 100%; max-height: 75vh; border-radius: 14px; border: 1px solid var(--border); }
            .slider-wrap {
              position: relative; display: inline-block; max-width: 520px; width: 100%;
              border-radius: 14px; overflow: hidden; border: 1px solid var(--border);
            }
            .slider-wrap img { display: block; width: 100%; height: auto; }
            .slider-overlay { position: absolute; inset: 0; overflow: hidden; }
            .slider-line {
              position: absolute; top: 0; bottom: 0; width: 2px; background: #fff;
              box-shadow: 0 0 12px rgba(0,0,0,0.6); pointer-events: none;
            }
            .slider-input { width: 100%; max-width: 520px; margin-top: 12px; }
            .vote-bar {
              margin-top: 18px; background: var(--surface); border: 1px solid var(--border);
              border-radius: 14px; padding: 16px 20px; max-width: 1100px;
              display: flex; flex-wrap: wrap; gap: 12px; align-items: center; justify-content: space-between;
            }
            .vote-actions { display: flex; flex-wrap: wrap; gap: 8px; }
            .vote-btn {
              background: var(--surface-2); color: var(--text); border: 1px solid var(--border);
              padding: 9px 16px; border-radius: 9px; font-weight: 600;
            }
            .vote-btn.selected { background: #f5f7fb; color: #0b0d12; border-color: #f5f7fb; }
            .reveal-btn {
              background: var(--amber); color: #fff; padding: 9px 16px; border-radius: 9px; font-weight: 600;
            }
            .scorecard {
              margin-top: 18px; background: var(--surface); border: 1px solid rgba(16,185,129,0.4);
              border-radius: 14px; padding: 18px 20px; max-width: 1100px;
            }
            .scorecard h2 { margin: 0 0 10px; font-size: 16px; }
            .score-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 12px; margin: 12px 0; }
            .score-tile { background: var(--surface-2); border: 1px solid var(--border); border-radius: 10px; padding: 12px; }
            .score-tile .val { font-size: 24px; font-weight: 700; margin-top: 4px; }
            .rubric {
              margin-top: 24px; background: var(--surface); border: 1px solid var(--border);
              border-radius: 14px; padding: 18px; max-width: 1100px;
            }
            .rubric h2 { margin: 0 0 12px; font-size: 15px; }
            .checks { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 10px; font-size: 13px; color: var(--muted); }
            label.chk { display: flex; gap: 8px; align-items: center; cursor: pointer; }
            .hint { font-size: 12px; color: var(--muted); margin-left: auto; }
          </style>
        </head>
        <body>
          <header>
            <h1>\(safeTitle)</h1>
            <div class="badges" id="headerBadges">
              \(headerBadgesHTML)
            </div>
          </header>

          <div class="toolbar">
            <div class="tabs" id="stateTabs"></div>
            <div class="modes" id="modeTabs">
              <button data-mode="side" class="active">Side by Side</button>
              <button data-mode="slider">Wipe Slider</button>
              <button data-mode="flip">Toggle Flip</button>
            </div>
            <span class="hint">\(shortcutHint)</span>
          </div>

          <div class="stage" id="stage"></div>
          <div id="blindControls"></div>
          <div id="revealPanel"></div>

          <section class="rubric">
            <h2>Cupertino Craft &amp; Design Award Check</h2>
            <div class="checks">
              <label class="chk"><input type="checkbox" /> Clarity &amp; Contrast (AA &ge; 4.5:1)</label>
              <label class="chk"><input type="checkbox" /> Deference &amp; Native Floor</label>
              <label class="chk"><input type="checkbox" /> Materials &amp; Liquid Glass</label>
              <label class="chk"><input type="checkbox" /> Direct Manipulation &amp; Zero-Jump</label>
              <label class="chk"><input type="checkbox" /> Adaptivity &amp; Continuous Reflow</label>
              <label class="chk"><input type="checkbox" /> Accessibility &amp; AX2/AX3 Scaling</label>
              <label class="chk"><input type="checkbox" /> Restraint (Zero Invented Chrome)</label>
              <label class="chk"><input type="checkbox" /> Signature Moment &amp; Soul</label>
            </div>
          </section>

          <script>
            const SLIDES = \(slidesJSON);
            const LABEL_A = \(jsonStringLiteral(labelA));
            const LABEL_B = \(jsonStringLiteral(labelB));
            const BLIND_MODE = \(blind ? "true" : "false");
            let activeIndex = 0;
            let mode = "side";
            let flipShowingRight = false;
            let sliderPct = 50;
            let revealed = !BLIND_MODE;
            const votes = {}; // slideIndex -> "X" | "Y" | "tie"

            const stateTabs = document.getElementById("stateTabs");
            const modeTabs = document.getElementById("modeTabs");
            const stage = document.getElementById("stage");
            const blindControls = document.getElementById("blindControls");
            const revealPanel = document.getElementById("revealPanel");
            const headerBadges = document.getElementById("headerBadges");

            function slideLabels(slide) {
              if (!BLIND_MODE) {
                return { left: `A — ${LABEL_A}`, right: `B — ${LABEL_B}`, leftClass: "a", rightClass: "b" };
              }
              if (!revealed) {
                return { left: "Candidate X", right: "Candidate Y", leftClass: "neutral", rightClass: "neutral" };
              }
              const leftTrue = slide.xIsA ? LABEL_A : LABEL_B;
              const rightTrue = slide.xIsA ? LABEL_B : LABEL_A;
              const leftClass = slide.xIsA ? "a" : "b";
              const rightClass = slide.xIsA ? "b" : "a";
              return { left: `X — ${leftTrue}`, right: `Y — ${rightTrue}`, leftClass, rightClass };
            }

            function renderHeader() {
              if (!BLIND_MODE) return;
              if (revealed) {
                headerBadges.innerHTML = `
                  <span class="badge blind-pill">Revealed</span>
                  <span class="badge a">A — ${escapeHtml(LABEL_A)}</span>
                  <span class="badge b">B — ${escapeHtml(LABEL_B)}</span>`;
              } else {
                headerBadges.innerHTML = `
                  <span class="badge blind-pill">Blind Pepsi Challenge</span>
                  <span class="badge neutral">Candidate X</span>
                  <span class="badge neutral">Candidate Y</span>`;
              }
            }

            function renderTabs() {
              stateTabs.innerHTML = "";
              SLIDES.forEach((s, i) => {
                const btn = document.createElement("button");
                btn.textContent = s.state;
                if (i === activeIndex) btn.classList.add("active");
                if (BLIND_MODE && votes[i]) btn.classList.add("voted");
                btn.onclick = () => { activeIndex = i; render(); };
                stateTabs.appendChild(btn);
              });
              modeTabs.querySelectorAll("button").forEach(btn => {
                btn.classList.toggle("active", btn.dataset.mode === mode);
              });
            }

            function recordVote(choice) {
              votes[activeIndex] = choice;
              render();
            }

            function renderBlindControls() {
              if (!BLIND_MODE) {
                blindControls.innerHTML = "";
                revealPanel.innerHTML = "";
                return;
              }
              const currentVote = votes[activeIndex] || null;
              const votedCount = Object.keys(votes).length;
              blindControls.innerHTML = `
                <div class="vote-bar">
                  <div class="vote-actions">
                    <button class="vote-btn ${currentVote === "X" ? "selected" : ""}" id="voteX">Prefer Candidate X (1)</button>
                    <button class="vote-btn ${currentVote === "tie" ? "selected" : ""}" id="voteTie">Tie (2)</button>
                    <button class="vote-btn ${currentVote === "Y" ? "selected" : ""}" id="voteY">Prefer Candidate Y (3)</button>
                  </div>
                  <div style="display:flex;gap:12px;align-items:center;">
                    <span style="font-size:13px;color:var(--muted);">Voted ${votedCount} / ${SLIDES.length} screens</span>
                    <button class="reveal-btn" id="toggleReveal">${revealed ? "Hide True Labels" : "Reveal True Labels"}</button>
                  </div>
                </div>`;
              document.getElementById("voteX").onclick = () => recordVote("X");
              document.getElementById("voteTie").onclick = () => recordVote("tie");
              document.getElementById("voteY").onclick = () => recordVote("Y");
              document.getElementById("toggleReveal").onclick = () => { revealed = !revealed; render(); };

              if (!revealed) {
                revealPanel.innerHTML = "";
                return;
              }
              let winsA = 0, winsB = 0, ties = 0;
              const rows = SLIDES.map((s, i) => {
                const v = votes[i];
                let picked = "Unvoted";
                if (v === "tie") { ties++; picked = "Tie"; }
                else if (v === "X") {
                  if (s.xIsA) { winsA++; picked = LABEL_A; } else { winsB++; picked = LABEL_B; }
                } else if (v === "Y") {
                  if (s.xIsA) { winsB++; picked = LABEL_B; } else { winsA++; picked = LABEL_A; }
                }
                return `<tr><td style="padding:6px 10px;">${escapeHtml(s.state)}</td><td style="padding:6px 10px;">${escapeHtml(s.xIsA ? LABEL_A : LABEL_B)}</td><td style="padding:6px 10px;">${escapeHtml(s.xIsA ? LABEL_B : LABEL_A)}</td><td style="padding:6px 10px;font-weight:600;">${escapeHtml(picked)}</td></tr>`;
              }).join("");

              revealPanel.innerHTML = `
                <section class="scorecard">
                  <h2>Blind Challenge Results — True Labels Revealed</h2>
                  <div class="score-grid">
                    <div class="score-tile"><div style="font-size:12px;color:var(--muted);">${escapeHtml(LABEL_A)}</div><div class="val" style="color:#60a5fa;">${winsA}</div></div>
                    <div class="score-tile"><div style="font-size:12px;color:var(--muted);">${escapeHtml(LABEL_B)}</div><div class="val" style="color:#34d399;">${winsB}</div></div>
                    <div class="score-tile"><div style="font-size:12px;color:var(--muted);">Ties</div><div class="val">${ties}</div></div>
                  </div>
                  <table style="width:100%;border-collapse:collapse;font-size:13px;color:var(--muted);">
                    <thead><tr style="text-align:left;border-bottom:1px solid var(--border);color:var(--text);">
                      <th style="padding:6px 10px;">Screen</th><th style="padding:6px 10px;">Candidate X</th><th style="padding:6px 10px;">Candidate Y</th><th style="padding:6px 10px;">Your Vote</th>
                    </tr></thead>
                    <tbody>${rows}</tbody>
                  </table>
                </section>`;
            }

            function render() {
              renderHeader();
              renderTabs();
              const slide = SLIDES[activeIndex];
              if (!slide) return;
              const lbl = slideLabels(slide);
              if (mode === "side") {
                stage.innerHTML = `
                  <div class="side-by-side">
                    <div class="panel"><span class="badge ${lbl.leftClass}">${escapeHtml(lbl.left)}</span><img src="${slide.a}" alt="${escapeHtml(lbl.left)}" /></div>
                    <div class="panel"><span class="badge ${lbl.rightClass}">${escapeHtml(lbl.right)}</span><img src="${slide.b}" alt="${escapeHtml(lbl.right)}" /></div>
                  </div>`;
              } else if (mode === "slider") {
                stage.innerHTML = `
                  <div style="display:flex;flex-direction:column;align-items:center;width:100%;">
                    <div style="display:flex;gap:12px;margin-bottom:10px;">
                      <span class="badge ${lbl.leftClass}">Left: ${escapeHtml(lbl.left)}</span>
                      <span class="badge ${lbl.rightClass}">Right: ${escapeHtml(lbl.right)}</span>
                    </div>
                    <div class="slider-wrap">
                      <img src="${slide.b}" alt="${escapeHtml(lbl.right)}" />
                      <div class="slider-overlay" id="overlay" style="clip-path: inset(0 ${100 - sliderPct}% 0 0);">
                        <img src="${slide.a}" alt="${escapeHtml(lbl.left)}" />
                      </div>
                      <div class="slider-line" id="line" style="left:${sliderPct}%;"></div>
                    </div>
                    <input class="slider-input" id="range" type="range" min="0" max="100" value="${sliderPct}" />
                  </div>`;
                const range = document.getElementById("range");
                range.oninput = (e) => {
                  sliderPct = Number(e.target.value);
                  document.getElementById("overlay").style.clipPath = `inset(0 ${100 - sliderPct}% 0 0)`;
                  document.getElementById("line").style.left = `${sliderPct}%`;
                };
              } else {
                const src = flipShowingRight ? slide.b : slide.a;
                const badgeClass = flipShowingRight ? lbl.rightClass : lbl.leftClass;
                const label = flipShowingRight ? lbl.right : lbl.left;
                stage.innerHTML = `
                  <div class="panel" style="cursor:pointer;" id="flipPanel">
                    <span class="badge ${badgeClass}">${escapeHtml(label)} (click or press Space to toggle)</span>
                    <img src="${src}" alt="${escapeHtml(label)}" />
                  </div>`;
                document.getElementById("flipPanel").onclick = () => { flipShowingRight = !flipShowingRight; render(); };
              }
              renderBlindControls();
            }

            function escapeHtml(s) {
              return s.replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/"/g,"&quot;");
            }

            modeTabs.querySelectorAll("button").forEach(btn => {
              btn.onclick = () => { mode = btn.dataset.mode; render(); };
            });

            window.addEventListener("keydown", (e) => {
              if (e.key === "a" || e.key === "A" || e.key === "x" || e.key === "X") { mode = "flip"; flipShowingRight = false; render(); }
              else if (e.key === "b" || e.key === "B" || e.key === "y" || e.key === "Y") { mode = "flip"; flipShowingRight = true; render(); }
              else if (e.code === "Space") { e.preventDefault(); mode = "flip"; flipShowingRight = !flipShowingRight; render(); }
              else if (BLIND_MODE && e.key === "1") { recordVote("X"); }
              else if (BLIND_MODE && e.key === "2") { recordVote("tie"); }
              else if (BLIND_MODE && e.key === "3") { recordVote("Y"); }
            });

            render();
          </script>
        </body>
        </html>
        """
    }

    private static func imageSource(path: String, embed: Bool) -> String {
        if embed, let data = try? Data(contentsOf: URL(fileURLWithPath: path)) {
            let ext = URL(fileURLWithPath: path).pathExtension.lowercased()
            let mime = (ext == "jpg" || ext == "jpeg") ? "image/jpeg" : "image/png"
            return "data:\(mime);base64,\(data.base64EncodedString())"
        }
        return URL(fileURLWithPath: path).lastPathComponent
    }

    private static func htmlEscape(_ s: String) -> String {
        s
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private static func jsonStringLiteral(_ s: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [s]),
              let raw = String(data: data, encoding: .utf8) else {
            return "\"\""
        }
        return String(raw.dropFirst().dropLast())
    }

    private static func slugify(_ text: String) -> String {
        let lower = text.lowercased()
        let allowed = lower.map { ch -> Character in
            ch.isLetter || ch.isNumber ? ch : "-"
        }
        let collapsed = String(allowed)
            .split(separator: "-")
            .joined(separator: "-")
        return collapsed.isEmpty ? "state" : collapsed
    }
}
