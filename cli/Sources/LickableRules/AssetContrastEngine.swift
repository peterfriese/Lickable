import Foundation
import LickableCore

public struct SRGBColor: Sendable, Equatable, Codable {
    public let r: Double
    public let g: Double
    public let b: Double
    public let a: Double

    public init(r: Double, g: Double, b: Double, a: Double = 1.0) {
        self.r = min(max(r, 0), 1)
        self.g = min(max(g, 0), 1)
        self.b = min(max(b, 0), 1)
        self.a = min(max(a, 0), 1)
    }

    public init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(r: r, g: g, b: b, a: alpha)
    }

    public var hexString: String {
        let ri = Int((r * 255.0).rounded())
        let gi = Int((g * 255.0).rounded())
        let bi = Int((b * 255.0).rounded())
        if a < 0.999 {
            let ai = Int((a * 255.0).rounded())
            return String(format: "#%02X%02X%02X%02X", ri, gi, bi, ai)
        }
        return String(format: "#%02X%02X%02X", ri, gi, bi)
    }

    public func composited(over background: SRGBColor) -> SRGBColor {
        if a >= 0.999 { return self }
        let outR = r * a + background.r * (1.0 - a)
        let outG = g * a + background.g * (1.0 - a)
        let outB = b * a + background.b * (1.0 - a)
        return SRGBColor(r: outR, g: outG, b: outB, a: 1.0)
    }

    public var relativeLuminance: Double {
        func linearize(_ c: Double) -> Double {
            c <= 0.04045 ? (c / 12.92) : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linearize(r) + 0.7152 * linearize(g) + 0.0722 * linearize(b)
    }

    public func contrastRatio(against background: SRGBColor) -> Double {
        let fg = composited(over: background)
        let l1 = max(fg.relativeLuminance, background.relativeLuminance)
        let l2 = min(fg.relativeLuminance, background.relativeLuminance)
        return (l1 + 0.05) / (l2 + 0.05)
    }
}

public enum WCAGGrade: String, Sendable, Equatable, Codable {
    case aaa = "AAA"
    case aa = "AA"
    case aaLarge = "AA-Large"
    case fail = "Fail"

    public init(ratio: Double) {
        if ratio >= 7.0 {
            self = .aaa
        } else if ratio >= 4.5 {
            self = .aa
        } else if ratio >= 3.0 {
            self = .aaLarge
        } else {
            self = .fail
        }
    }
}

public struct ContrastCheckResult: Sendable, Equatable, Codable {
    public let appearance: String
    public let foregroundHex: String
    public let backgroundName: String
    public let backgroundHex: String
    public let ratio: Double
    public let grade: WCAGGrade
    public let passesThreshold: Bool

    public init(
        appearance: String,
        foregroundHex: String,
        backgroundName: String,
        backgroundHex: String,
        ratio: Double,
        grade: WCAGGrade,
        passesThreshold: Bool
    ) {
        self.appearance = appearance
        self.foregroundHex = foregroundHex
        self.backgroundName = backgroundName
        self.backgroundHex = backgroundHex
        self.ratio = (ratio * 100).rounded() / 100
        self.grade = grade
        self.passesThreshold = passesThreshold
    }
}

public struct ColorSetAudit: Sendable, Equatable, Codable {
    public let name: String
    public let relativePath: String
    public let hasDarkVariant: Bool
    public let hasHighContrastVariant: Bool
    public let checks: [ContrastCheckResult]

    public var failingChecks: [ContrastCheckResult] {
        checks.filter { !$0.passesThreshold }
    }

    public var passesAll: Bool {
        failingChecks.isEmpty
    }
}

public struct ContrastReport: Sendable, Equatable, Codable {
    public let target: String
    public let minRatio: Double
    public let colorSetsScanned: Int
    public let totalChecks: Int
    public let passingChecks: Int
    public let failingChecks: Int
    public let missingDarkVariants: Int
    public let colorSets: [ColorSetAudit]
}

public enum AssetContrastEngine {
    // Apple canonical semantic iOS surface grounds
    public static let lightSystemBackground = SRGBColor(hex: 0xFFFFFF)
    public static let lightGroupedBackground = SRGBColor(hex: 0xF2F2F7)
    public static let darkSystemBackground = SRGBColor(hex: 0x000000)
    public static let darkGroupedSecondary = SRGBColor(hex: 0x1C1C1E)
    public static let darkElevatedTertiary = SRGBColor(hex: 0x2C2C2E)
    public static let highContrastLightBackground = SRGBColor(hex: 0xFFFFFF)
    public static let highContrastDarkBackground = SRGBColor(hex: 0x000000)

    public static func audit(targetPath: String, minRatio: Double = 4.5) -> ContrastReport {
        let rootURL = URL(fileURLWithPath: targetPath).resolvingSymlinksInPath().standardizedFileURL
        let colorSetFiles = discoverColorSetFiles(at: rootURL)
        var audits: [ColorSetAudit] = []

        for fileURL in colorSetFiles {
            let resolvedFile = fileURL.resolvingSymlinksInPath().standardizedFileURL
            let relPath = makeRelative(resolvedFile.path, to: rootURL.path)
            let name = fileURL.deletingLastPathComponent().deletingPathExtension().lastPathComponent
            if let audit = auditColorSet(fileURL: fileURL, name: name, relativePath: relPath, minRatio: minRatio) {
                audits.append(audit)
            }
        }

        audits.sort { lhs, rhs in
            if lhs.name != rhs.name { return lhs.name < rhs.name }
            return lhs.relativePath < rhs.relativePath
        }

        let totalChecks = audits.reduce(0) { $0 + $1.checks.count }
        let failingChecks = audits.reduce(0) { $0 + $1.failingChecks.count }
        let missingDark = audits.filter { !$0.hasDarkVariant }.count

        return ContrastReport(
            target: rootURL.path,
            minRatio: minRatio,
            colorSetsScanned: audits.count,
            totalChecks: totalChecks,
            passingChecks: totalChecks - failingChecks,
            failingChecks: failingChecks,
            missingDarkVariants: missingDark,
            colorSets: audits
        )
    }

    public static func toFindings(from report: ContrastReport) -> [Finding] {
        var findings: [Finding] = []
        for set in report.colorSets {
            // Skip obvious surface/background tokens when checking foreground text contrast
            let lowerName = set.name.lowercased()
            let isLikelyBackground = lowerName.contains("background") || lowerName.contains("surface") || lowerName.contains("ground")

            if !set.hasDarkVariant {
                findings.append(Finding(
                    ruleID: "LK-C02",
                    lickID: LickID.assetContrast.rawValue,
                    category: .assetCatalog,
                    severity: .warn,
                    file: set.relativePath,
                    line: 1,
                    column: 1,
                    title: "Color set missing Dark Mode appearance variant",
                    message: "Color set `\(set.name)` defines only an Any/Light appearance and omits a dedicated Dark Mode variant.",
                    snippet: "\(set.name).colorset/Contents.json",
                    fix: "Add an explicit Dark Appearance variant in `\(set.name).colorset/Contents.json` tuned for `#000000` and Elevated Dark `#1C1C1E`/`#2C2C2E` surfaces.",
                    appleDocRef: AppleDocRef(higTopic: "dark-mode")
                ))
            }

            if !isLikelyBackground {
                for failure in set.failingChecks {
                    findings.append(Finding(
                        ruleID: "LK-C01",
                        lickID: LickID.assetContrast.rawValue,
                        category: .assetCatalog,
                        severity: failure.ratio < 3.0 ? .error : .warn,
                        file: set.relativePath,
                        line: 1,
                        column: 1,
                        title: "Asset Catalog color fails WCAG AA contrast",
                        message: "`\(set.name)` (\(failure.appearance) \(failure.foregroundHex)) achieves \(String(format: "%.2f", failure.ratio)):1 against \(failure.backgroundName) (\(failure.backgroundHex)) — below \(String(format: "%.1f", report.minRatio)):1.",
                        snippet: "\(set.name) [\(failure.appearance)] \(failure.foregroundHex) vs \(failure.backgroundHex)",
                        fix: "Adjust `\(set.name)` for \(failure.appearance) so contrast reaches >=4.5:1 (or >=7.0:1 for High Contrast).",
                        appleDocRef: AppleDocRef(higTopic: "color")
                    ))
                }
            }
        }
        return findings
    }

    private static func auditColorSet(
        fileURL: URL,
        name: String,
        relativePath: String,
        minRatio: Double
    ) -> ColorSetAudit? {
        guard let data = try? Data(contentsOf: fileURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let colors = json["colors"] as? [[String: Any]] else {
            return nil
        }

        var lightColor: SRGBColor?
        var darkColor: SRGBColor?
        var lightHC: SRGBColor?
        var darkHC: SRGBColor?

        for entry in colors {
            guard let colorDict = entry["color"] as? [String: Any],
                  let parsed = parseColorDict(colorDict) else {
                continue
            }

            let appearances = entry["appearances"] as? [[String: Any]] ?? []
            var isDark = false
            var isHighContrast = false
            for app in appearances {
                let kind = (app["appearance"] as? String ?? "").lowercased()
                let value = (app["value"] as? String ?? "").lowercased()
                if kind == "luminosity" && value == "dark" {
                    isDark = true
                } else if kind == "contrast" && value == "high" {
                    isHighContrast = true
                }
            }

            switch (isDark, isHighContrast) {
            case (false, false):
                if lightColor == nil { lightColor = parsed }
            case (true, false):
                if darkColor == nil { darkColor = parsed }
            case (false, true):
                if lightHC == nil { lightHC = parsed }
            case (true, true):
                if darkHC == nil { darkHC = parsed }
            }
        }

        guard lightColor != nil || darkColor != nil || lightHC != nil || darkHC != nil else {
            return nil
        }

        let hasDark = darkColor != nil || darkHC != nil
        let hasHC = lightHC != nil || darkHC != nil
        var checks: [ContrastCheckResult] = []

        func evaluate(_ label: String, fg: SRGBColor, bgName: String, bg: SRGBColor, threshold: Double) {
            let ratio = fg.contrastRatio(against: bg)
            checks.append(ContrastCheckResult(
                appearance: label,
                foregroundHex: fg.hexString,
                backgroundName: bgName,
                backgroundHex: bg.hexString,
                ratio: ratio,
                grade: WCAGGrade(ratio: ratio),
                passesThreshold: ratio >= threshold
            ))
        }

        if let light = lightColor {
            evaluate("Light", fg: light, bgName: "systemBackground", bg: lightSystemBackground, threshold: minRatio)
            evaluate("Light", fg: light, bgName: "systemGroupedBackground", bg: lightGroupedBackground, threshold: minRatio)
        }

        if let effectiveDark = darkColor ?? lightColor {
            let label = darkColor != nil ? "Dark" : "Dark (fallback)"
            evaluate(label, fg: effectiveDark, bgName: "systemBackground", bg: darkSystemBackground, threshold: minRatio)
            evaluate(label, fg: effectiveDark, bgName: "secondarySystemGroupedBackground", bg: darkGroupedSecondary, threshold: minRatio)
            evaluate("Elevated Dark", fg: effectiveDark, bgName: "tertiarySystemBackground", bg: darkElevatedTertiary, threshold: minRatio)
        }

        if let lhc = lightHC {
            evaluate("Light High Contrast", fg: lhc, bgName: "systemBackground", bg: highContrastLightBackground, threshold: max(minRatio, 4.5))
        }

        if let dhc = darkHC {
            evaluate("Dark High Contrast", fg: dhc, bgName: "systemBackground", bg: highContrastDarkBackground, threshold: max(minRatio, 4.5))
        }

        return ColorSetAudit(
            name: name,
            relativePath: relativePath,
            hasDarkVariant: hasDark,
            hasHighContrastVariant: hasHC,
            checks: checks
        )
    }

    public static func parseColorDict(_ dict: [String: Any]) -> SRGBColor? {
        guard let components = dict["components"] as? [String: Any] else { return nil }
        let colorSpace = (dict["color-space"] as? String ?? "srgb").lowercased()
        let alpha = parseComponent(components["alpha"]) ?? 1.0

        if let whiteVal = parseComponent(components["white"]) {
            return SRGBColor(r: whiteVal, g: whiteVal, b: whiteVal, a: alpha)
        }

        guard let r = parseComponent(components["red"]),
              let g = parseComponent(components["green"]),
              let b = parseComponent(components["blue"]) else {
            return nil
        }

        if colorSpace == "display-p3" {
            // Convert Display P3 to approximate sRGB for WCAG 2.1 luminance computation
            func toLinear(_ c: Double) -> Double {
                c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            func toSRGB(_ l: Double) -> Double {
                let clamped = min(max(l, 0), 1)
                return clamped <= 0.0031308 ? 12.92 * clamped : 1.055 * pow(clamped, 1.0 / 2.4) - 0.055
            }
            let lr = toLinear(r), lg = toLinear(g), lb = toLinear(b)
            let sr = 1.2249401 * lr - 0.2249401 * lg + 0.0 * lb
            let sg = -0.0420569 * lr + 1.0420569 * lg + 0.0 * lb
            let sb = -0.0196376 * lr - 0.0786361 * lg + 1.0982737 * lb
            return SRGBColor(r: toSRGB(sr), g: toSRGB(sg), b: toSRGB(sb), a: alpha)
        }

        return SRGBColor(r: r, g: g, b: b, a: alpha)
    }

    private static func parseComponent(_ raw: Any?) -> Double? {
        if let num = raw as? Double {
            return num > 1.0 ? num / 255.0 : num
        }
        if let intVal = raw as? Int {
            return Double(intVal) / 255.0
        }
        guard let str = raw as? String else { return nil }
        let trimmed = str.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("0x") {
            let hexPart = String(trimmed.dropFirst(2))
            guard let byte = UInt32(hexPart, radix: 16) else { return nil }
            return Double(byte) / 255.0
        }
        if let val = Double(trimmed) {
            if !trimmed.contains(".") && val > 1.0 {
                return val / 255.0
            }
            return val
        }
        return nil
    }

    private static func discoverColorSetFiles(at rootURL: URL) -> [URL] {
        let fm = FileManager.default
        let skipped: Set<String> = [
            ".git", ".build", ".swiftpm", "DerivedData", "Pods", "Carthage", "SourcePackages", "node_modules"
        ]
        var found: [URL] = []

        if rootURL.lastPathComponent == "Contents.json" && rootURL.deletingLastPathComponent().pathExtension == "colorset" {
            return [rootURL]
        }

        guard let enumerator = fm.enumerator(
            at: rootURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        while let item = enumerator.nextObject() as? URL {
            let name = item.lastPathComponent
            if skipped.contains(name) {
                enumerator.skipDescendants()
                continue
            }
            if item.pathExtension == "colorset" {
                let contents = item.appendingPathComponent("Contents.json")
                if fm.fileExists(atPath: contents.path) {
                    found.append(contents)
                }
                enumerator.skipDescendants()
            }
        }
        return found.sorted { $0.path < $1.path }
    }

    private static func makeRelative(_ absolutePath: String, to rootPath: String) -> String {
        let prefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
        if absolutePath.hasPrefix(prefix) {
            return String(absolutePath.dropFirst(prefix.count))
        }
        return URL(fileURLWithPath: absolutePath).lastPathComponent
    }
}
