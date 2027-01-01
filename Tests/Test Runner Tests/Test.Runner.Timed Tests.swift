import Environment
import File_System
import Standard_Library_Extensions_Test_Support
import Synchronization
import Test_Runner_Test_Support
import Testing

extension Test::Test.Runner {
    @Suite(.hang)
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

extension Test::Test.Runner.`Timed Tests` {
    @Test
    func `a timed test of more iterations than memory can hold starts, and ends with the first error`() async {
        await #expect(processExitsWith: .success) {
            var traits = Test::Test.Trait.Collection()
            traits.timed = .init(iteration: .init(count: 1_125_899_906_842_624))
            let runs = Mutex(0)
            do throws(Test::Test.Trait.Scope.Provider.Error) {
                try await Test::Test.Trait.Scope.Provider.timed.provide(.stub("measured"), traits) { () async throws(Test::Test.Trait.Scope.Provider.Error) in
                    runs.withLock { $0 += 1 }
                    throw .baselineMissing(test: "stop", path: "")
                }
                preconditionFailure("the error of the operation ends the test")
            } catch {
                precondition(runs.withLock { $0 } == 1, "the first error ends it")
            }
        }
    }

    @Test
    func `a timed test runs its warm-up and its iterations, and its diagnostic holds what was asked`() async {
        await #expect(processExitsWith: .success) {
            try await File.Directory.temporary { (directory: File.Directory) async throws in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))

                func measured(
                    _ evaluation: Test::Test.Benchmark.Evaluation
                ) async throws -> (runs: Int, failed: Bool, diagnostic: Test::Test.Diagnostic?) {
                    let runs = Mutex(0)
                    var traits = Test::Test.Trait.Collection()
                    traits.timed = .init(iteration: .init(count: 3, warmup: 2), evaluation: evaluation)
                    var failed = false
                    do throws(Test::Test.Trait.Scope.Provider.Error) {
                        try await Test::Test.Trait.Scope.Provider.timed.provide(.stub("measured"), traits) { runs.withLock { $0 += 1 } }
                    } catch {
                        failed = true
                    }
                    let diagnostics = await Test::Test.Diagnostic.Collector.shared.drain()
                    precondition(diagnostics.count == 1, "one diagnostic for a timed test")
                    return (runs.withLock { $0 }, failed, diagnostics.first)
                }

                let plain = try await measured(.init())
                precondition(plain.runs == 5 && !plain.failed, "two warm-up runs and three measured ones")
                precondition(plain.diagnostic?.measurement.durations.count == 3, "a warm-up is not measured")
                precondition(plain.diagnostic?.allocations == nil, "allocations are not tracked unless asked")

                let tracked = try await measured(.init(threshold: .seconds(3600), trackAllocations: true))
                precondition(tracked.diagnostic?.allocations?.count == 3, "one count for each iteration")
                precondition(!tracked.failed && tracked.diagnostic?.exceedanceFactor == nil, "within its threshold")

                let over = try await measured(.init(threshold: .zero))
                precondition(over.failed && over.diagnostic?.exceedanceFactor != nil, "over its threshold")
            }
        }
    }

    @Test
    func `a run prints each diagnostic and one summary, and only a run with timed tests does`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            try await File.Directory.temporary { (directory: File.Directory) async throws in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))
                func run(_ modifiers: [Test::Test.Trait.Collection.Modifier]) async -> [Test::Test.Event.Kind] {
                    var registry = Test::Test.Plan.Registry()
                    registry.add(id: .stub("one"), modifiers: modifiers) {}
                    registry.add(id: .stub("two"), modifiers: modifiers) {}
                    let (reporter, spy) = Test::Test.Reporter.Spy.make()
                    _ = await Test::Test.Runner(reporter: reporter).run(registry.finalize())
                    return spy.events.map(\.kind)
                }

                let timed = await run([.timed(iterations: 1)])
                precondition(timed.count { $0 == .performance } == 2 && timed.count { $0 == .benchmarks } == 1, "reported")
                let plain = await run([])
                precondition(!plain.contains(.performance) && !plain.contains(.benchmarks), "nothing was measured")
            }
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)
        #expect(output.split(separator: "PERFORMANCE MEASUREMENT", omittingEmptySubsequences: false).count == 3)
        #expect(output.split(separator: "PERFORMANCE SUMMARY", omittingEmptySubsequences: false).count == 2)
    }

    @Test
    func `a timed test slower than its baseline allows fails and says by how much`() async {
        await #expect(processExitsWith: .success) {
            try await File.Directory.temporary { (directory: File.Directory) async throws in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))
                var traits = Test::Test.Trait.Collection()
                traits.timed = .init(iteration: .init(count: 1), evaluation: .init(baselineTolerance: -1_000_000))

                try await Test::Test.Trait.Scope.Provider.timed.provide(.stub("measured"), traits) {}
                do throws(Test::Test.Trait.Scope.Provider.Error) {
                    try await Test::Test.Trait.Scope.Provider.timed.provide(.stub("measured"), traits) {}
                    preconditionFailure("every change is above a tolerance this low")
                } catch {
                    guard case .benchmarkFailed(.regressionDetected(let test, _, _, _, _, let tolerance)) = error else {
                        preconditionFailure("\(error)")
                    }
                    precondition(test == "measured" && tolerance == -1_000_000, "the error names the test and its tolerance")
                }
            }
        }
    }
}

extension Test::Test.Runner.`Timed Tests` {
    @Test
    func `a timed test whose task is cancelled still ends, and stores nothing`() async {
        await #expect(processExitsWith: .success) {
            try await File.Directory.temporary { (directory: File.Directory) async throws in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))
                var registry = Test::Test.Plan.Registry()
                registry.add(id: .stub("cancelled"), modifiers: [.timed(iterations: 1, baselineTolerance: 1)]) {
                    unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                }
                let (reporter, _) = Test::Test.Reporter.Spy.make()

                let result = await Test::Test.Runner(reporter: reporter).run(registry.finalize())

                precondition(result.passed == 1, "\(result)")
                let stored = Test::Test.ID.stub("cancelled")
                let fingerprint = Test::Test.Environment.capture().fingerprint
                let baseline = Test::Test.Baseline.Storage.path(root: directory.path, testID: stored, fingerprint: fingerprint)
                precondition(!File(baseline).stat.exists, "a cancelled test has no baseline")
                let history = Test::Test.History.Storage.load(
                    at: Test::Test.History.Storage.path(root: directory.path, testID: stored, fingerprint: fingerprint)
                )
                precondition(history.isEmpty, "a cancelled test has no history")
            }
        }
    }
}
