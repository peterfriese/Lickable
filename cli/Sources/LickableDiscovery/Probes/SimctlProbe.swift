import Foundation

public struct SimctlProbe: ToolProbe {
    public let id = "simctl"
    public let displayName = "Xcode Simulators (xcrun simctl)"
    public let capabilities: Set<ToolCapability> = [.simulatorLifecycle, .screenshots]
    public let defaultPriority: [ToolCapability: Int] = [
        .simulatorLifecycle: 50,
        .screenshots: 50,
    ]

    public init() {}

    public func probe(in context: DiscoveryContext) async -> ProbeResult {
        let output = await context.processRunner.run(
            executable: "/usr/bin/xcrun",
            arguments: ["simctl", "list", "devices", "runtimes", "--json"]
        )
        guard output.succeeded,
              let data = output.stdout.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return ProbeResult(
                id: id,
                displayName: displayName,
                available: false,
                capabilities: Array(capabilities),
                priorities: defaultPriority
            )
        }

        var iosRuntimesSet: Set<String> = []
        if let runtimes = json["runtimes"] as? [[String: Any]] {
            for rt in runtimes {
                let isAvailable = (rt["isAvailable"] as? Bool) ?? true
                guard isAvailable, let name = rt["name"] as? String else { continue }
                if name.lowercased().hasPrefix("ios") {
                    iosRuntimesSet.insert(name)
                }
            }
        }
        let iosRuntimes = iosRuntimesSet.sorted()

        var allDeviceNames: [String] = []
        if let devicesMap = json["devices"] as? [String: [[String: Any]]] {
            for (runtimeKey, devices) in devicesMap where runtimeKey.lowercased().contains("ios") {
                for device in devices {
                    let isAvailable = (device["isAvailable"] as? Bool) ?? true
                    guard isAvailable, let name = device["name"] as? String else { continue }
                    allDeviceNames.append(name)
                }
            }
        }

        let uniqueDevices = Array(Set(allDeviceNames)).sorted()
        let compactIPhone = Self.pickPreferredIPhone(from: uniqueDevices)
        let iPad = Self.pickPreferredIPad(from: uniqueDevices)
        let iPhoneDuo = Self.pickPreferredDuo(from: uniqueDevices)

        var metadata: [String: String] = [
            "deviceCount": "\(uniqueDevices.count)",
        ]
        if let compactIPhone { metadata["compactIPhone"] = compactIPhone }
        if let iPad { metadata["iPad"] = iPad }
        if let iPhoneDuo { metadata["iPhoneDuo"] = iPhoneDuo }

        return ProbeResult(
            id: id,
            displayName: displayName,
            available: true,
            via: "cli",
            path: "/usr/bin/xcrun",
            capabilities: Array(capabilities),
            priorities: defaultPriority,
            metadata: metadata,
            subItems: iosRuntimes
        )
    }

    private static func pickPreferredDuo(from names: [String]) -> String? {
        names.last { $0.lowercased().contains("duo") || $0.lowercased().contains("fold") }
    }

    private static func pickPreferredIPhone(from names: [String]) -> String? {
        let nonDuo = names.filter {
            let lower = $0.lowercased()
            return lower.hasPrefix("iphone") && !lower.contains("duo") && !lower.contains("fold")
        }
        if let pro = nonDuo.last(where: { $0.contains("Pro") && !$0.contains("Max") }) {
            return pro
        }
        return nonDuo.last
    }

    private static func pickPreferredIPad(from names: [String]) -> String? {
        let ipads = names.filter { $0.lowercased().hasPrefix("ipad") }
        if let pro = ipads.last(where: { $0.contains("Pro") }) {
            return pro
        }
        return ipads.last
    }
}
