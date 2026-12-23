import Environment
import File_System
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
