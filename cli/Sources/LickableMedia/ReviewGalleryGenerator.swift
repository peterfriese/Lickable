import Foundation
import LickableCore

public struct ComparisonBundle: Sendable, Equatable, Codable {
    public let title: String
    public let labelA: String
    public let labelB: String
    public let outputDirectory: String
    public let htmlGalleryPath: String
    public let markdownSummaryPath: String
    public let sheets: [ContactSheetResult]
}

public enum ReviewGalleryGenerator {
    public static func generateBundle(
        pairs: [ComparisonPair],
        title: String,
        labelA: String,
        labelB: String,
        outputDirectory: String,
        embedImages: Bool = true
    ) throws -> ComparisonBundle {
        let outURL = URL(fileURLWithPath: outputDirectory).standardizedFileURL
        try FileManager.default.createDirectory(at: outURL, withIntermediateDirectories: true)

        var sheets: [ContactSheetResult] = []
        for (idx, pair) in pairs.enumerated() {
            let slug = slugify(pair.stateName)
            let pngPath = outURL.appendingPathComponent("compare-\(String(format: "%02d", idx + 1))-\(slug).png").path
            let sheet = try ContactSheetCompositor.renderPair(
                pair,
                labelA: labelA,
                labelB: labelB,
                outputPath: pngPath
            )
            sheets.append(sheet)
        }

        let htmlPath = outURL.appendingPathComponent("review-gallery.html").path
        let html = buildHTML(
            title: title,
            labelA: labelA,
            labelB: labelB,
            sheets: sheets,
            embedImages: embedImages
        )
        try html.write(toFile: htmlPath, atomically: true, encoding: .utf8)

        let mdPath = outURL.appendingPathComponent("comparison-summary.md").path
        let markdown = buildMarkdown(
            title: title,
            labelA: labelA,
            labelB: labelB,
            sheets: sheets,
            htmlGalleryPath: htmlPath
        )
        try markdown.write(toFile: mdPath, atomically: true, encoding: .utf8)

        return ComparisonBundle(
            title: title,
            labelA: labelA,
            labelB: labelB,
            outputDirectory: outURL.path,
            htmlGalleryPath: htmlPath,
            markdownSummaryPath: mdPath,
            sheets: sheets
        )
    }

    private static func buildMarkdown(
        title: String,
        labelA: String,
        labelB: String,
        sheets: [ContactSheetResult],
        htmlGalleryPath: String
    ) -> String {
        var lines: [String] = []
        lines.append("# \(title)")
        lines.append("")
        lines.append("- **Variant A:** \(labelA)")
        lines.append("- **Variant B:** \(labelB)")
        lines.append("- **Interactive Gallery:** `\(URL(fileURLWithPath: htmlGalleryPath).lastPathComponent)`")
        lines.append("")
        lines.append("## Contact Sheets")
        lines.append("")
        for sheet in sheets {
            let pngName = URL(fileURLWithPath: sheet.outputPNGPath).lastPathComponent
            lines.append("### \(sheet.stateName)")
            lines.append("![\(sheet.stateName) — \(labelA) vs \(labelB)](\(pngName))")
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
        lines.append("")
        return lines.joined(separator: "\n")
    }

    private static func buildHTML(
        title: String,
        labelA: String,
        labelB: String,
        sheets: [ContactSheetResult],
        embedImages: Bool
    ) -> String {
        let safeTitle = htmlEscape(title)
        let safeA = htmlEscape(labelA)
        let safeB = htmlEscape(labelB)

        var slideEntries: [String] = []
        for sheet in sheets {
            let srcA = imageSource(path: sheet.pathA, embed: embedImages)
            let srcB = imageSource(path: sheet.pathB, embed: embedImages)
            let srcComposite = imageSource(path: sheet.outputPNGPath, embed: embedImages)
            let jsonObj: [String: String] = [
                "state": sheet.stateName,
                "a": srcA,
                "b": srcB,
                "composite": srcComposite,
            ]
            if let data = try? JSONSerialization.data(withJSONObject: jsonObj, options: [.withoutEscapingSlashes]),
               let str = String(data: data, encoding: .utf8) {
                slideEntries.append(str)
            }
        }
        let slidesJSON = "[\(slideEntries.joined(separator: ","))]"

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
              --border: rgba(255,255,255,0.12);
              --text: #f5f7fb;
              --muted: #98a2b3;
              --a: #2563eb;
              --b: #ec4855;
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
            .badges { display: flex; gap: 10px; font-size: 13px; }
            .badge { padding: 4px 12px; border-radius: 999px; font-weight: 600; }
            .badge.a { background: var(--a); }
            .badge.b { background: var(--b); }
            .toolbar { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-bottom: 20px; }
            .tabs, .modes { display: flex; gap: 6px; background: var(--surface); padding: 4px; border-radius: 10px; border: 1px solid var(--border); }
            button {
              background: transparent; color: var(--muted); border: 0; padding: 8px 14px;
              border-radius: 7px; font-size: 13px; font-weight: 500; cursor: pointer;
            }
            button.active { background: rgba(255,255,255,0.14); color: var(--text); }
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
            <div class="badges">
              <span class="badge a">A — \(safeA)</span>
              <span class="badge b">B — \(safeB)</span>
            </div>
          </header>

          <div class="toolbar">
            <div class="tabs" id="stateTabs"></div>
            <div class="modes" id="modeTabs">
              <button data-mode="side" class="active">Side by Side</button>
              <button data-mode="slider">Wipe Slider</button>
              <button data-mode="flip">Toggle Flip</button>
            </div>
            <span class="hint">Shortcuts: <strong>A</strong> / <strong>B</strong> / <strong>Space</strong> (flip)</span>
          </div>

          <div class="stage" id="stage"></div>

          <section class="rubric">
            <h2>7-Pillar Cupertino Craft Check</h2>
            <div class="checks">
              <label class="chk"><input type="checkbox" /> Clarity &amp; Contrast (AA &ge; 4.5:1)</label>
              <label class="chk"><input type="checkbox" /> Deference &amp; Native Floor</label>
              <label class="chk"><input type="checkbox" /> Materials &amp; Liquid Glass</label>
              <label class="chk"><input type="checkbox" /> Direct Manipulation &amp; Zero-Jump</label>
              <label class="chk"><input type="checkbox" /> Adaptivity &amp; Continuous Reflow</label>
              <label class="chk"><input type="checkbox" /> Accessibility &amp; AX2/AX3 Scaling</label>
              <label class="chk"><input type="checkbox" /> Restraint (Zero Invented Chrome)</label>
            </div>
          </section>

          <script>
            const SLIDES = \(slidesJSON);
            const LABEL_A = \(jsonStringLiteral(labelA));
            const LABEL_B = \(jsonStringLiteral(labelB));
            let activeIndex = 0;
            let mode = "side";
            let flipShowingB = false;
            let sliderPct = 50;

            const stateTabs = document.getElementById("stateTabs");
            const modeTabs = document.getElementById("modeTabs");
            const stage = document.getElementById("stage");

            function renderTabs() {
              stateTabs.innerHTML = "";
              SLIDES.forEach((s, i) => {
                const btn = document.createElement("button");
                btn.textContent = s.state;
                if (i === activeIndex) btn.classList.add("active");
                btn.onclick = () => { activeIndex = i; render(); };
                stateTabs.appendChild(btn);
              });
              modeTabs.querySelectorAll("button").forEach(btn => {
                btn.classList.toggle("active", btn.dataset.mode === mode);
              });
            }

            function render() {
              renderTabs();
              const slide = SLIDES[activeIndex];
              if (!slide) return;
              if (mode === "side") {
                stage.innerHTML = `
                  <div class="side-by-side">
                    <div class="panel"><span class="badge a">A — ${escapeHtml(LABEL_A)}</span><img src="${slide.a}" alt="Variant A" /></div>
                    <div class="panel"><span class="badge b">B — ${escapeHtml(LABEL_B)}</span><img src="${slide.b}" alt="Variant B" /></div>
                  </div>`;
              } else if (mode === "slider") {
                stage.innerHTML = `
                  <div style="display:flex;flex-direction:column;align-items:center;width:100%;">
                    <div class="slider-wrap">
                      <img src="${slide.b}" alt="Variant B" />
                      <div class="slider-overlay" id="overlay" style="clip-path: inset(0 ${100 - sliderPct}% 0 0);">
                        <img src="${slide.a}" alt="Variant A" />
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
                const src = flipShowingB ? slide.b : slide.a;
                const badgeClass = flipShowingB ? "b" : "a";
                const label = flipShowingB ? `B — ${LABEL_B}` : `A — ${LABEL_A}`;
                stage.innerHTML = `
                  <div class="panel" style="cursor:pointer;" id="flipPanel">
                    <span class="badge ${badgeClass}">${escapeHtml(label)} (click or press Space to toggle)</span>
                    <img src="${src}" alt="${escapeHtml(label)}" />
                  </div>`;
                document.getElementById("flipPanel").onclick = () => { flipShowingB = !flipShowingB; render(); };
              }
            }

            function escapeHtml(s) {
              return s.replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/"/g,"&quot;");
            }

            modeTabs.querySelectorAll("button").forEach(btn => {
              btn.onclick = () => { mode = btn.dataset.mode; render(); };
            });

            window.addEventListener("keydown", (e) => {
              if (e.key === "a" || e.key === "A") { mode = "flip"; flipShowingB = false; render(); }
              else if (e.key === "b" || e.key === "B") { mode = "flip"; flipShowingB = true; render(); }
              else if (e.code === "Space") { e.preventDefault(); mode = "flip"; flipShowingB = !flipShowingB; render(); }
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
