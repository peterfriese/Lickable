import Foundation
import LickableCore

public enum SARIFRenderer {
    public static func render(report: ScanReport, registry: LickRegistry = .default) throws -> String {
        let allRules = registry.allRules
        var ruleDescriptors: [[String: Any]] = allRules.map { rule in
            var entry: [String: Any] = [
                "id": rule.id,
                "name": rule.name,
                "shortDescription": ["text": rule.name],
                "fullDescription": ["text": rule.summary],
                "help": ["text": rule.fix],
                "defaultConfiguration": ["level": sarifLevel(rule.defaultSeverity)],
                "properties": [
                    "lick": rule.lickID.rawValue,
                    "category": rule.category.rawValue,
                ],
            ]
            if let topic = rule.appleDocRef?.higTopic {
                entry["helpUri"] = "https://developer.apple.com/design/human-interface-guidelines/\(topic)"
            }
            return entry
        }

        // Include Asset Catalog contrast rule descriptors
        ruleDescriptors.append([
            "id": "LK-C01",
            "name": "Asset Catalog color fails WCAG AA contrast",
            "shortDescription": ["text": "Asset Catalog color fails WCAG AA contrast"],
            "help": ["text": "Tune the color set for Light, Dark, and Elevated Dark to reach >=4.5:1."],
            "helpUri": "https://developer.apple.com/design/human-interface-guidelines/color",
            "defaultConfiguration": ["level": "warning"],
        ])
        ruleDescriptors.append([
            "id": "LK-C02",
            "name": "Color set missing Dark Mode appearance variant",
            "shortDescription": ["text": "Color set missing Dark Mode appearance variant"],
            "help": ["text": "Add an explicit Dark Appearance variant in Contents.json."],
            "helpUri": "https://developer.apple.com/design/human-interface-guidelines/dark-mode",
            "defaultConfiguration": ["level": "warning"],
        ])

        let results: [[String: Any]] = report.findings.map { f in
            [
                "ruleId": f.ruleID,
                "level": sarifLevel(f.severity),
                "message": [
                    "text": "\(f.message) Fix: \(f.fix)"
                ],
                "locations": [
                    [
                        "physicalLocation": [
                            "artifactLocation": [
                                "uri": f.file
                            ],
                            "region": [
                                "startLine": max(f.line, 1),
                                "startColumn": max(f.column, 1),
                                "snippet": ["text": f.snippet],
                            ],
                        ]
                    ]
                ],
                "properties": [
                    "lick": f.lickID,
                    "category": f.category.rawValue,
                ],
            ]
        }

        let sarif: [String: Any] = [
            "$schema": "https://json.schemastore.org/sarif-2.1.0.json",
            "version": "2.1.0",
            "runs": [
                [
                    "tool": [
                        "driver": [
                            "name": "Lickable",
                            "version": LickableVersion.current,
                            "informationUri": "https://github.com/peterfriese/Lickable",
                            "rules": ruleDescriptors,
                        ]
                    ],
                    "results": results,
                ]
            ],
        ]

        let data = try JSONSerialization.data(withJSONObject: sarif, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    private static func sarifLevel(_ severity: RuleSeverity) -> String {
        switch severity {
        case .error: return "error"
        case .warn: return "warning"
        case .info: return "note"
        }
    }
}
