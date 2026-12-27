import Foundation

public enum MCPConfigScanner {
    public static func candidateConfigPaths(in context: DiscoveryContext) -> [String] {
        let home = context.homeDirectory
        return [
            "\(home)/.gemini/antigravity/mcp_config.json",
            "\(home)/.claude.json",
            "\(home)/.cursor/mcp.json",
            "\(context.projectRoot)/.mcp.json",
        ]
    }

    public static func findServer(
        matching keywords: [String],
        in context: DiscoveryContext
    ) -> String? {
        let lowerKeywords = keywords.map { $0.lowercased() }
        for path in candidateConfigPaths(in: context) {
            guard let content = context.fileSystem.readFile(atPath: path),
                  let data = content.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                continue
            }
            if containsMatchingServer(in: json, keywords: lowerKeywords) {
                return path
            }
        }
        return nil
    }

    private static func containsMatchingServer(in dict: [String: Any], keywords: [String]) -> Bool {
        let serverMapKeys = ["mcpServers", "servers"]
        for mapKey in serverMapKeys {
            if let servers = dict[mapKey] as? [String: Any] {
                for (name, config) in servers {
                    let lowerName = name.lowercased()
                    if keywords.contains(where: { lowerName.contains($0) }) {
                        return true
                    }
                    if let cfgDict = config as? [String: Any] {
                        let command = (cfgDict["command"] as? String ?? "").lowercased()
                        let url = (cfgDict["url"] as? String ?? cfgDict["serverUrl"] as? String ?? "").lowercased()
                        let args = (cfgDict["args"] as? [String] ?? []).joined(separator: " ").lowercased()
                        let combined = "\(command) \(url) \(args)"
                        if keywords.contains(where: { combined.contains($0) }) {
                            return true
                        }
                    }
                }
            }
        }
        return false
    }
}
