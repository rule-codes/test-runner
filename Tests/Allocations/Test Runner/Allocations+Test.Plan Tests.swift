#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Dispatch
    import Test
    import Test_Runner
    import Test_Runner_Test_Support
    import Testing

    private final class Silent: Test::Test.Reporter.Sink.Implementation, Sendable {
        func send(_ event: Test::Test.Event) async {}
        func finish() async {}
    }

    extension Allocations {
        private static let id = Test::Test.ID.stub("a")
        private static let diagnostics = Test::Test.Diagnostic.Collector()
        private static let body = Test::Test.Body.sync {}
        private static let entry = Test::Test.Plan.Entry.stub("a")
        private static let node = Test::Test.Plan.Node(id: Self.id, body: Self.body)
        private static let plan: Test::Test.Plan = {
            var registry = Test::Test.Plan.Registry()
            registry.add(id: Self.id, body: Self.body)
            return registry.finalize()
        }()
        private static let runner = Test::Test.Runner(reporter: Test::Test.Reporter { Test::Test.Reporter.Sink(Silent()) })
        private static let result: Test::Test.Runner.Result = {
            // SAFETY: written once by the task before the semaphore signals, and read only after the wait.
            nonisolated(unsafe) var result: Test::Test.Runner.Result?
            let semaphore = DispatchSemaphore(value: 0)
            Task {
                result = await Self.runner.run(Self.plan)
                semaphore.signal()
            }
            semaphore.wait()
            return result!
        }()

        @Test
        func `Test.Plan.Entry.init by hand`() {
            Self.record("Test.Plan.Entry.init(id:modifiers:body:)", expected: 0) {
                Benchmark.consume(Test::Test.Plan.Entry(id: Self.id, body: Self.body))
            }
        }

        @Test
        func `Test.Plan.Node.init by hand`() {
            Self.record("Test.Plan.Node.init(id:modifiers:body:traits:)", expected: 0) {
                Benchmark.consume(Test::Test.Plan.Node(id: Self.id, body: Self.body))
            }
        }

        @Test
        func `Test.Diagnostic.Collector.drain() by hand`() {
            Self.record("Test.Diagnostic.Collector.drain()", expected: 0) {
                _ = await Self.diagnostics.drain()
            }
        }

        @Test
        func `Test.Plan.Registry.finalize() by hand`() {
            // CEILING: 28 — a registry is consumed, so each call makes and fills its own; the plan is a tree of keyed nodes.
            Self.record("Test.Plan.Registry.finalize()", expected: 28) {
                var registry = Test::Test.Plan.Registry()
                registry.add(id: Self.id, body: Self.body)
                Benchmark.consume(registry.finalize())
            }
        }

        @Test
        func `Test.Plan.Registry.add(suite:) by hand`() {
            Self.record("Test.Plan.Registry.add(suite:)", expected: 1) {
                var registry = Test::Test.Plan.Registry()
                registry.add(suite: Test::Test.Suite.Registration(id: Self.id))
                Benchmark.consume(registry.count)
            }
        }

        @Test
        func `Test.Plan.Registry.add(id:modifiers:body:) with a body by hand`() {
            Self.record("Test.Plan.Registry.add(id: Test.ID, modifiers: [Test.Trait.Collection.Modifier], body: Test.Body)", expected: 1) {
                var registry = Test::Test.Plan.Registry()
                registry.add(id: Self.id, body: Self.body)
                Benchmark.consume(registry.count)
            }
        }

        @Test
        func `Test.Plan.Registry.add(id:modifiers:body:) with a function by hand`() {
            Self.record(
                "Test.Plan.Registry.add(id: Test.ID, modifiers: [Test.Trait.Collection.Modifier], body: () throws(E) -> Void)",
                expected: 2
            ) {
                var registry = Test::Test.Plan.Registry()
                registry.add(id: Self.id, body: { () throws(Never) in })
                Benchmark.consume(registry.count)
            }
        }

        @Test
        func `Test.Plan.Registry.add(id:modifiers:body:) with an async function by hand`() {
            Self.record(
                "Test.Plan.Registry.add(id: Test.ID, modifiers: [Test.Trait.Collection.Modifier], body: () async throws(E) -> Void)",
                expected: 2
            ) {
                var registry = Test::Test.Plan.Registry()
                registry.add(id: Self.id, body: { () async throws(Never) in })
                Benchmark.consume(registry.count)
            }
        }

        @Test
        func `Test.Plan.entries by hand`() {
            Self.record("Test.Plan.entries", expected: 6) { Benchmark.consume(Self.plan.entries) }
        }

        @Test
        func `Test.Plan.isEmpty by hand`() {
            Self.record("Test.Plan.isEmpty", expected: 0) { Benchmark.consume(Self.plan.isEmpty) }
        }

        @Test
        func `Test.Plan.count by hand`() {
            Self.record("Test.Plan.count", expected: 6) { Benchmark.consume(Self.plan.count) }
        }

        @Test
        func `Test.Plan.components(for:) by hand`() {
            Self.record("Test.Plan.components(for:)", expected: 2) { Benchmark.consume(Test::Test.Plan.components(for: Self.id)) }
        }

        @Test
        func `Test.Plan.filter(_:) by hand`() {
            Self.record("Test.Plan.filter(_:)", expected: 38) { Benchmark.consume(Self.plan.filter { _ in true }) }
        }

        @Test
        func `Test.Plan.filter(tags:) by hand`() {
            Self.record("Test.Plan.filter(tags:)", expected: 15) { Benchmark.consume(Self.plan.filter(tags: Test::Test.Trait.Tags())) }
        }

        @Test
        func `Test.Plan.filter(module:) by hand`() {
            Self.record("Test.Plan.filter(module:)", expected: 11) { Benchmark.consume(Self.plan.filter(module: "a")) }
        }

        @Test
        func `Test.Plan.sorted() by hand`() {
            Self.record("Test.Plan.sorted()", expected: 38) { Benchmark.consume(Self.plan.sorted()) }
        }

        @Test
        func `Test.Suite.Registration.init by hand`() {
            Self.record("Test.Suite.Registration.init(id:modifiers:)", expected: 0) {
                Benchmark.consume(Test::Test.Suite.Registration(id: Self.id))
            }
        }

        @Test
        func `Test.Body.run() by hand`() {
            Self.record("Test.Body.run()", expected: 0) {
                do { try await Self.body.run() } catch {}
            }
        }

        @Test
        func `Test.Body.isSync by hand`() {
            Self.record("Test.Body.isSync", expected: 0) { Benchmark.consume(Self.body.isSync) }
        }

        @Test
        func `Test.Body.isAsync by hand`() {
            Self.record("Test.Body.isAsync", expected: 0) { Benchmark.consume(Self.body.isAsync) }
        }

        @Test
        func `Test.Runner.run(_:) by hand`() {
            Self.record("Test.Runner.run(_:)", expected: 140) { Benchmark.consume(await Self.runner.run(Self.plan)) }
        }

        @Test
        func `Test.Runner.run(_:concurrency:) by hand`() {
            Self.record("Test.Runner.run(_:concurrency:)", expected: 140) {
                Benchmark.consume(await Self.runner.run(Self.plan, concurrency: .automatic))
            }
        }

        @Test
        func `Test.Runner.Result.hasFailures by hand`() {
            Self.record("Test.Runner.Result.hasFailures", expected: 0) { Benchmark.consume(Self.result.hasFailures) }
        }

        @Test
        func `Test.Runner.Result.allPassed by hand`() {
            Self.record("Test.Runner.Result.allPassed", expected: 0) { Benchmark.consume(Self.result.allPassed) }
        }
    }
#endif
