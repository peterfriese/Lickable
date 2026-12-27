import Foundation

public enum ToolCapability: String, Sendable, Hashable, Codable, CaseIterable {
    case buildAndRun
    case simulatorLifecycle
    case screenshots
    case accessibilityTree
    case uiAutomation
    case appleDocs
    case linting
}

public struct CommandOutput: Sendable, Equatable {
    public let exitCode: Int32
    public let stdout: String
    public let stderr: String

    public var succeeded: Bool { exitCode == 0 }

    public init(exitCode: Int32, stdout: String = "", stderr: String = "") {
        self.exitCode = exitCode
        self.stdout = stdout
        self.stderr = stderr
    }
}

public protocol ProcessRunning: Sendable {
    func run(executable: String, arguments: [String]) async -> CommandOutput
    func which(_ command: String) async -> String?
}

public protocol FileSystemProbing: Sendable {
    func fileExists(atPath path: String) -> Bool
    func readFile(atPath path: String) -> String?
    func listDirectory(atPath path: String) -> [String]
}

public struct SystemProcessRunner: ProcessRunning {
    public init() {}

    public func run(executable: String, arguments: [String]) async -> CommandOutput {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                if executable.hasPrefix("/") {
                    process.executableURL = URL(fileURLWithPath: executable)
                    process.arguments = arguments
                } else {
                    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
                    process.arguments = [executable] + arguments
                }

                let stdoutPipe = Pipe()
                let stderrPipe = Pipe()
                process.standardOutput = stdoutPipe
                process.standardError = stderrPipe

                do {
                    try process.run()
                    let outData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                    let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                    process.waitUntilExit()
                    let stdout = String(data: outData, encoding: .utf8) ?? ""
                    let stderr = String(data: errData, encoding: .utf8) ?? ""
                    continuation.resume(returning: CommandOutput(
                        exitCode: process.terminationStatus,
                        stdout: stdout,
                        stderr: stderr
                    ))
                } catch {
                    continuation.resume(returning: CommandOutput(
                        exitCode: -1,
                        stdout: "",
                        stderr: error.localizedDescription
                    ))
                }
            }
        }
    }

    public func which(_ command: String) async -> String? {
        let output = await run(executable: "/usr/bin/which", arguments: [command])
        guard output.succeeded else { return nil }
        let trimmed = output.stdout.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

public struct SystemFileSystemProbe: FileSystemProbing {
    public init() {}

    public func fileExists(atPath path: String) -> Bool {
        FileManager.default.fileExists(atPath: path)
    }

    public func readFile(atPath path: String) -> String? {
        try? String(contentsOfFile: path, encoding: .utf8)
    }

    public func listDirectory(atPath path: String) -> [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: path))?.sorted() ?? []
    }
}

public struct DiscoveryContext: Sendable {
    public let projectRoot: String
    public let homeDirectory: String
    public let environment: [String: String]
    public let processRunner: any ProcessRunning
    public let fileSystem: any FileSystemProbing

    public init(
        projectRoot: String,
        homeDirectory: String = FileManager.default.homeDirectoryForCurrentUser.path,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        processRunner: any ProcessRunning = SystemProcessRunner(),
        fileSystem: any FileSystemProbing = SystemFileSystemProbe()
    ) {
        self.projectRoot = projectRoot
        self.homeDirectory = homeDirectory
        self.environment = environment
        self.processRunner = processRunner
        self.fileSystem = fileSystem
    }
}

public struct ProbeResult: Sendable, Equatable, Codable {
    public let id: String
    public let displayName: String
    public let available: Bool
    public let via: String?
    public let path: String?
    public let version: String?
    public let capabilities: [ToolCapability]
    public let priorities: [String: Int]
    public let metadata: [String: String]
    public let subItems: [String]

    public init(
        id: String,
        displayName: String,
        available: Bool,
        via: String? = nil,
        path: String? = nil,
        version: String? = nil,
        capabilities: [ToolCapability] = [],
        priorities: [ToolCapability: Int] = [:],
        metadata: [String: String] = [:],
        subItems: [String] = []
    ) {
        self.id = id
        self.displayName = displayName
        self.available = available
        self.via = via
        self.path = path
        self.version = version
        self.capabilities = capabilities
        self.priorities = Dictionary(uniqueKeysWithValues: priorities.map { ($0.key.rawValue, $0.value) })
        self.metadata = metadata
        self.subItems = subItems
    }

    public func priority(for capability: ToolCapability) -> Int {
        priorities[capability.rawValue] ?? 50
    }
}

public protocol ToolProbe: Sendable {
    var id: String { get }
    var displayName: String { get }
    var capabilities: Set<ToolCapability> { get }
    var defaultPriority: [ToolCapability: Int] { get }

    func probe(in context: DiscoveryContext) async -> ProbeResult
}
