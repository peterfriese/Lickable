import ArgumentParser
import Foundation
import LickableCore

@main
struct LickableCLI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "lickable",
        abstract: "Apple-native SwiftUI design, AST audit, and environment discovery CLI.",
        version: LickableVersion.current,
        subcommands: [
            DetectCommand.self,
            ContrastCommand.self,
            LicksCommand.self,
            SoulCommand.self,
            DoctorCommand.self,
            IgnoresCommand.self,
            ContextCommand.self,
            CompareCommand.self,
            EvalCommand.self,
            InstallCommand.self,
            UpdateCommand.self,
        ],
        defaultSubcommand: nil
    )
}
