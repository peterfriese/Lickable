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
        var watchRuntimesSet: Set<String> = []
        var visionRuntimesSet: Set<String> = []
        if let runtimes = json["runtimes"] as? [[String: Any]] {
            for rt in runtimes {
                let isAvailable = (rt["isAvailable"] as? Bool) ?? true
                guard isAvailable, let name = rt["name"] as? String else { continue }
                let lower = name.lowercased()
                if lower.hasPrefix("ios") {
                    iosRuntimesSet.insert(name)
                } else if lower.hasPrefix("watchos") {
                    watchRuntimesSet.insert(name)
                } else if lower.hasPrefix("visionos") || lower.hasPrefix("xros") {
                    visionRuntimesSet.insert(name)
                }
            }
        }
        let iosRuntimes = iosRuntimesSet.sorted()
        let watchRuntimes = watchRuntimesSet.sorted()
        let visionRuntimes = visionRuntimesSet.sorted()

        var iosDeviceNames: [String] = []
        var watchDeviceNames: [String] = []
        var visionDeviceNames: [String] = []
        if let devicesMap = json["devices"] as? [String: [[String: Any]]] {
            for (runtimeKey, devices) in devicesMap {
                let lowerKey = runtimeKey.lowercased()
                for device in devices {
                    let isAvailable = (device["isAvailable"] as? Bool) ?? true
                    guard isAvailable, let name = device["name"] as? String else { continue }
                    if lowerKey.contains("ios") {
                        iosDeviceNames.append(name)
                    } else if lowerKey.contains("watchos") {
                        watchDeviceNames.append(name)
                    } else if lowerKey.contains("visionos") || lowerKey.contains("xros") {
                        visionDeviceNames.append(name)
                    }
                }
            }
        }

        let uniqueDevices = Array(Set(iosDeviceNames)).sorted()
        let compactIPhone = Self.pickPreferredIPhone(from: uniqueDevices)
        let iPad = Self.pickPreferredIPad(from: uniqueDevices)
        let iPhoneDuo = Self.pickPreferredDuo(from: uniqueDevices)
        let appleWatch = Array(Set(watchDeviceNames)).sorted().last
        let visionPro = Array(Set(visionDeviceNames)).sorted().last

        var metadata: [String: String] = [
            "deviceCount": "\(uniqueDevices.count)",
        ]
        if let compactIPhone { metadata["compactIPhone"] = compactIPhone }
        if let iPad { metadata["iPad"] = iPad }
        if let iPhoneDuo { metadata["iPhoneDuo"] = iPhoneDuo }
        if let appleWatch { metadata["appleWatch"] = appleWatch }
        if let visionPro { metadata["visionPro"] = visionPro }
        if !watchRuntimes.isEmpty { metadata["watchOSRuntimes"] = watchRuntimes.joined(separator: ",") }
        if !visionRuntimes.isEmpty { metadata["visionOSRuntimes"] = visionRuntimes.joined(separator: ",") }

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
