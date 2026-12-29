import Foundation

public enum AcousticEnvironment: String, CaseIterable, Identifiable, Codable, Sendable {
    case urban
    case nature
    case studio
    case conversation

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .urban: return "Urban"
        case .nature: return "Nature"
        case .studio: return "Studio"
        case .conversation: return "Conversation"
        }
    }

    public var symbolName: String {
        switch self {
        case .urban: return "tram.fill"
        case .nature: return "leaf.fill"
        case .studio: return "waveform"
        case .conversation: return "person.2.fill"
        }
    }
}

public enum PlaybackSpeed: Double, CaseIterable, Identifiable, Codable, Sendable {
    case threeQuarter = 0.75
    case normal = 1.0
    case onePointTwoFive = 1.25
    case onePointFive = 1.5
    case double = 2.0

    public var id: Double { rawValue }

    public var label: String {
        switch self {
        case .threeQuarter: return "0.75×"
        case .normal: return "1×"
        case .onePointTwoFive: return "1.25×"
        case .onePointFive: return "1.5×"
        case .double: return "2×"
        }
    }

    public func next() -> PlaybackSpeed {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .normal }
        return all[(idx + 1) % all.count]
    }
}

public struct ChapterMarker: Identifiable, Equatable, Hashable, Codable, Sendable {
    public let id: UUID
    public var timestamp: TimeInterval
    public var title: String

    public init(id: UUID = UUID(), timestamp: TimeInterval, title: String) {
        self.id = id
        self.timestamp = max(0, timestamp)
        self.title = title
    }
}

public struct FieldRecording: Identifiable, Equatable, Hashable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var location: String
    public var recordedAt: Date
    public var duration: TimeInterval
    public var environment: AcousticEnvironment
    public var notes: String
    public var tags: [String]
    public var waveformSamples: [Double]
    public var markers: [ChapterMarker]
    public var isPinned: Bool
    public var sampleRateHz: Int

    public init(
        id: UUID = UUID(),
        title: String,
        location: String,
        recordedAt: Date,
        duration: TimeInterval,
        environment: AcousticEnvironment,
        notes: String = "",
        tags: [String] = [],
        waveformSamples: [Double],
        markers: [ChapterMarker] = [],
        isPinned: Bool = false,
        sampleRateHz: Int = 48_000
    ) {
        self.id = id
        self.title = title
        self.location = location
        self.recordedAt = recordedAt
        self.duration = max(1, duration)
        self.environment = environment
        self.notes = notes
        self.tags = tags
        self.waveformSamples = waveformSamples
        self.markers = markers.sorted { $0.timestamp < $1.timestamp }
        self.isPinned = isPinned
        self.sampleRateHz = sampleRateHz
    }
}

public enum TimecodeFormatter {
    public static func formatPrecise(_ seconds: TimeInterval) -> String {
        let clamped = max(0, seconds)
        let totalTenths = Int((clamped * 10.0).rounded(.down))
        let tenths = totalTenths % 10
        let totalSeconds = totalTenths / 10
        let mins = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%02d:%02d.%d", mins, secs, tenths)
    }

    public static func formatCompact(_ seconds: TimeInterval) -> String {
        let clamped = max(0, Int(seconds.rounded()))
        let mins = clamped / 60
        let secs = clamped % 60
        return String(format: "%d:%02d", mins, secs)
    }

    public static func formatAccessible(_ seconds: TimeInterval, includeTenths: Bool = false) -> String {
        let clamped = max(0, seconds)
        if includeTenths {
            let totalTenths = Int((clamped * 10.0).rounded(.down))
            let tenths = totalTenths % 10
            let totalSeconds = totalTenths / 10
            let mins = totalSeconds / 60
            let secs = totalSeconds % 60
            let secText = tenths > 0 ? "\(secs).\(tenths) seconds" : (secs == 1 ? "1 second" : "\(secs) seconds")
            if mins > 0 {
                let minText = mins == 1 ? "1 minute" : "\(mins) minutes"
                return "\(minText), \(secText)"
            }
            return secText
        }

        let totalSeconds = Int(clamped.rounded())
        let hours = totalSeconds / 3600
        let mins = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60
        var parts: [String] = []
        if hours > 0 {
            parts.append(hours == 1 ? "1 hour" : "\(hours) hours")
        }
        if mins > 0 {
            parts.append(mins == 1 ? "1 minute" : "\(mins) minutes")
        }
        if secs > 0 || parts.isEmpty {
            parts.append(secs == 1 ? "1 second" : "\(secs) seconds")
        }
        return parts.joined(separator: ", ")
    }

    public static func generateWaveform(seed: Int, count: Int = 84) -> [Double] {
        guard count > 0 else { return [] }
        var state = UInt64(bitPattern: Int64(seed &* 2654435761)) ^ 0x9E3779B97F4A7C15
        var result: [Double] = []
        result.reserveCapacity(count)
        for i in 0..<count {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let rand = Double((state >> 33) & 0xFFFF) / Double(0xFFFF)
            let progress = Double(i) / Double(max(1, count - 1))
            let macro = 0.48 + 0.34 * sin(progress * .pi * 3.2 + Double(seed % 7))
            let envelope = sin(progress * .pi)
            let shaped = max(0.08, min(0.98, (macro * 0.65 + rand * 0.35) * (0.35 + 0.65 * envelope)))
            result.append((shaped * 1000).rounded() / 1000)
        }
        return result
    }
}
