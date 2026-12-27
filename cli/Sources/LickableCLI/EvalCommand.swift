import ArgumentParser
import Foundation
import LickableCore
import LickableEval

struct EvalCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "eval",
        abstract: "Run deterministic corpus, app-craft, and skill-hygiene evaluations for Lickable hill-climbing.",
        subcommands: [
            Tier1Subcommand.self,
            CorpusSubcommand.self,
            ScoreSubcommand.self,
            HygieneSubcommand.self,
        ],
        defaultSubcommand: Tier1Subcommand.self
    )

    struct Tier1Subcommand: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "tier1",
            abstract: "Run unified Tier 1 deterministic eval (corpus precision/recall + contrast + skill hygiene)."
        )

        @Argument(help: "Path to Lickable repository root (defaults to current directory).")
        var repoRoot: String = "."

        @Option(name: .long, help: "Corpus split: train, holdout, or all.")
        var split: String = "train"

        @Option(name: .long, help: "Custom path to eval corpus directory.")
        var corpusPath: String?

        @Option(name: .long, help: "Output format: markdown or json.")
        var format: String = "markdown"

        @Option(name: .long, help: "Maximum allowed clean-app false positive rate (default: 0.0).")
        var maxCleanFPR: Double = 0.0

        @Option(name: .long, help: "Optional output file path to write the rendered report.")
        var output: String?

        @Flag(name: .long, help: "Exit with code 1 if any guardrail fails.")
        var strict: Bool = false

        func run() async throws {
            guard let parsedSplit = EvalSplit(rawValue: split.lowercased()) else {
                throw ValidationError("--split must be 'train', 'holdout', or 'all'.")
            }
            guard format == "markdown" || format == "json" else {
                throw ValidationError("--format must be 'markdown' or 'json'.")
            }

            let report = await Tier1Evaluator.run(
                repoRoot: repoRoot,
                corpusPath: corpusPath,
                split: parsedSplit,
                maxCleanFPR: maxCleanFPR
            )

            let rendered: String
            if format == "json" {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let data = try encoder.encode(report)
                rendered = String(data: data, encoding: .utf8) ?? "{}"
            } else {
                rendered = EvalRenderer.renderMarkdown(report)
            }

            if let output {
                let outURL = URL(fileURLWithPath: output)
                try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try rendered.write(to: outURL, atomically: true, encoding: .utf8)
            }
            print(rendered)

            if strict && !report.allGuardrailsPassed {
                throw ExitCode(1)
            }
        }
    }

    struct CorpusSubcommand: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "corpus",
            abstract: "Evaluate AST rules and WCAG contrast accuracy across labeled eval corpus cases."
        )

        @Argument(help: "Path to evals/corpus directory.")
        var corpusPath: String = "evals/corpus"

        @Option(name: .long, help: "Corpus split: train, holdout, or all.")
        var split: String = "train"

        @Option(name: .long, help: "Output format: markdown or json.")
        var format: String = "markdown"

        @Flag(name: .long, help: "Exit with code 1 if any case fails.")
        var strict: Bool = false

        func run() async throws {
            guard let parsedSplit = EvalSplit(rawValue: split.lowercased()) else {
                throw ValidationError("--split must be 'train', 'holdout', or 'all'.")
            }
            guard format == "markdown" || format == "json" else {
                throw ValidationError("--format must be 'markdown' or 'json'.")
            }

            let report = await CorpusEvaluator.evaluate(corpusRoot: corpusPath, split: parsedSplit)
            if format == "json" {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let data = try encoder.encode(report)
                if let str = String(data: data, encoding: .utf8) {
                    print(str)
                }
            } else {
                print(EvalRenderer.renderMarkdown(report))
            }

            if strict && report.passedCases < report.totalCases {
                throw ExitCode(1)
            }
        }
    }

    struct ScoreSubcommand: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "score",
            abstract: "Compute a deterministic 0-100 Cupertino Craft Score for a SwiftUI app (optionally diffed against a --before JSON)."
        )

        @Argument(help: "Path to target SwiftUI app directory.")
        var path: String = "."

        @Option(name: .long, help: "Optional path to a previous AppCraftScore JSON for before/after delta computation.")
        var before: String?

        @Option(name: .long, help: "Optional build status: true or false.")
        var buildPassed: String?

        @Option(name: .long, help: "Output format: markdown or json.")
        var format: String = "markdown"

        func run() async throws {
            guard format == "markdown" || format == "json" else {
                throw ValidationError("--format must be 'markdown' or 'json'.")
            }
            let built: Bool?
            if let raw = buildPassed?.lowercased() {
                if raw == "true" || raw == "1" {
                    built = true
                } else if raw == "false" || raw == "0" {
                    built = false
                } else {
                    throw ValidationError("--build-passed must be 'true' or 'false'.")
                }
            } else {
                built = nil
            }

            let score = await AppCraftScorer.score(targetPath: path, buildPassed: built)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

            if let beforePath = before {
                let data = try Data(contentsOf: URL(fileURLWithPath: beforePath))
                let beforeScore = try JSONDecoder().decode(AppCraftScore.self, from: data)
                let delta = AppCraftScorer.compare(before: beforeScore, after: score)
                if format == "json" {
                    let out = try encoder.encode(delta)
                    if let str = String(data: out, encoding: .utf8) {
                        print(str)
                    }
                } else {
                    print(EvalRenderer.renderMarkdown(delta))
                }
            } else {
                if format == "json" {
                    let out = try encoder.encode(score)
                    if let str = String(data: out, encoding: .utf8) {
                        print(str)
                    }
                } else {
                    print(EvalRenderer.renderMarkdown(score))
                }
            }
        }
    }

    struct HygieneSubcommand: AsyncParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "hygiene",
            abstract: "Audit SKILL.md, rules/AGENTS.md, and playbooks for broken links, routing parity, and token/line budgets."
        )

        @Argument(help: "Path to Lickable repository root.")
        var repoRoot: String = "."

        @Option(name: .long, help: "Output format: markdown or json.")
        var format: String = "markdown"

        @Flag(name: .long, help: "Exit with code 1 if hygiene guardrails fail.")
        var strict: Bool = false

        func run() async throws {
            guard format == "markdown" || format == "json" else {
                throw ValidationError("--format must be 'markdown' or 'json'.")
            }
            let report = SkillHygieneEvaluator.evaluate(repoRoot: repoRoot)
            if format == "json" {
                let encoder = JSONEncoder()
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                let data = try encoder.encode(report)
                if let str = String(data: data, encoding: .utf8) {
                    print(str)
                }
            } else {
                print(EvalRenderer.renderMarkdown(report))
            }

            if strict && !report.passedGuardrails {
                throw ExitCode(1)
            }
        }
    }
}
