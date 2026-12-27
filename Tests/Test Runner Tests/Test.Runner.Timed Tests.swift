import Environment
import File_System
import Synchronization
import Test_Runner_Test_Support
import Testing

extension Test::Test.Runner {
    @Suite(.timeLimit(.minutes(1)))
    struct `Timed Tests` {}
}

extension Test::Test.Runner.`Timed Tests` {
    @Test
    func `a timed test keeps a baseline and history, reports them and fails over its threshold`() async {
        await #expect(processExitsWith: .success) {
            try await File.Directory.temporary { (directory: File.Directory) async throws in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))
                try Environment.write("SWIFT_BENCHMARK_HISTORY_MAX", to: "2")
                let log = directory.path / "events.jsonl"

                func run(threshold: Swift.Duration?) async -> Test::Test.Runner.Result {
                    var registry = Test::Test.Plan.Registry()
                    registry.add(
                        id: .stub("measured"),
                        modifiers: [
                            .timed(
                                iterations: 3,
                                warmup: 1,
                                threshold: threshold,
                                baselineTolerance: 1_000_000,
                                allocations: .tracked
                            )
                        ]
                    ) {}
                    registry.add(id: .stub("measured too"), modifiers: [.timed(iterations: 1, threshold: threshold)]) {}
                    let reporter = Test::Test.Reporter.structured(to: .init(stringLiteral: Swift.String(log)))
                    return await Test::Test.Runner(reporter: reporter).run(registry.finalize())
                }

                for _ in 0..<3 {
                    let result = await run(threshold: nil)
                    precondition(result.passed == 2, "timed tests without a threshold pass")
                }
                let over = await run(threshold: .zero)
                precondition(over.failed == 2, "a threshold of zero is always exceeded")

                let environment = Test::Test.Environment.capture()
                let id = Test::Test.ID.stub("measured")
                let baseline = Test::Test.Baseline.Storage.path(root: directory.path, testID: id, fingerprint: environment.fingerprint)
                let saved = try await Test::Test.Baseline.Storage.load(at: baseline)
                precondition(saved != nil, "the first run saved a baseline")
                let history = try await Test::Test.History.Storage.load(
                    root: directory.path,
                    testID: id,
                    fingerprint: environment.fingerprint
                )
                precondition(history.count == 2, "history is pruned to its bound")
                let events = try File(log).read.full { span in
                    span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
                }
                precondition(events.contains("performanceDiagnostic"), "the diagnostic was reported")
            }
        }
    }
}

extension Test::Test.Runner.`Timed Tests` {
    @Test
    func `the record mode decides whether a baseline is asked for, kept or replaced`() async {
        await #expect(processExitsWith: .success) {
            try await File.Directory.temporary { (directory: File.Directory) async throws in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))
                let id = Test::Test.ID.stub("measured")
                let fingerprint = Test::Test.Environment.capture().fingerprint
                let path = Test::Test.Baseline.Storage.path(root: directory.path, testID: id, fingerprint: fingerprint)

                func run(iterations: Cardinal) async throws -> (Test::Test.Runner.Result, Int?) {
                    var registry = Test::Test.Plan.Registry()
                    registry.add(id: id, modifiers: [.timed(iterations: iterations, baselineTolerance: 1_000_000_000)]) {}
                    let (reporter, _) = Test::Test.Reporter.Spy.make()
                    let result = await Test::Test.Runner(reporter: reporter).run(registry.finalize())
                    let kept = try await Test::Test.Baseline.Storage.load(at: path)
                    return (result, kept?.durations.count)
                }

                try Environment.write("SWIFT_BENCHMARK_RECORD", to: "never")
                let asked = try await run(iterations: 2)
                precondition(asked.0.failed == 1 && asked.1 == nil, "without a baseline the test fails and records none")

                try Environment.write("SWIFT_BENCHMARK_RECORD", to: "all")
                let first = try await run(iterations: 2)
                precondition(first.0.passed == 1 && first.1 == 2, "the first run records")
                let second = try await run(iterations: 3)
                precondition(second.0.passed == 1 && second.1 == 3, "each later run replaces the baseline")

                try Environment.write("SWIFT_BENCHMARK_RECORD", to: "normal")
                let third = try await run(iterations: 4)
                precondition(third.0.passed == 1 && third.1 == 3, "a normal run keeps the baseline")
            }
        }
    }

    @Test
    func `a timed test passes where nothing can be stored`() async {
        await #expect(processExitsWith: .success) {
            try await File.Directory.temporary { (directory: File.Directory) async throws in
                let file = directory.path / "file"
                try File(file).write.atomic("no directory")
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(file))
                var registry = Test::Test.Plan.Registry()
                registry.add(id: .stub("measured"), modifiers: [.timed(iterations: 1, baselineTolerance: 1)]) {}
                let (reporter, _) = Test::Test.Reporter.Spy.make()

                let result = await Test::Test.Runner(reporter: reporter).run(registry.finalize())

                precondition(result.passed == 1, "a store that fails does not fail the test")
            }
        }
    }

    @Test
    func `a warm-up count below zero runs no warm-up`() async {
        await #expect(processExitsWith: .success) {
            try await File.Directory.temporary { (directory: File.Directory) async throws in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))
                let runs = Mutex(0)
                let modifier = Test::Test.Trait.Collection.Modifier {
                    var configuration = Test::Test.Benchmark.Configuration(iteration: .init(count: 3))
                    configuration.iteration.warmup = -1
                    $0.timed = configuration
                }
                var registry = Test::Test.Plan.Registry()
                registry.add(id: .stub("timed"), modifiers: [modifier]) { runs.withLock { $0 += 1 } }
                let (reporter, _) = Test::Test.Reporter.Spy.make()

                let result = await Test::Test.Runner(reporter: reporter).run(registry.finalize())

                precondition(result.passed == 1, "the test passes")
                precondition(runs.withLock { $0 } == 3, "it runs once per iteration")
            }
        }
    }
}
