import Synchronization
import Test_Runner_Test_Support
import Testing
import Time

@testable import Test_Runner

extension Test::Test.Runner {
    @Suite(.timeLimit(.minutes(1)))
    struct `Trait Tests` {
        private final class Occupancy: Sendable {
            // SAFETY: a Mutex, not an actor: it guards only short updates of this record, none across an await.
            private let state = Mutex<(now: Int, peak: Int, order: [Swift.String])>((0, 0, []))

            func enter(_ name: Swift.String) async throws {
                state.withLock {
                    $0.now += 1
                    $0.peak = Swift.max($0.peak, $0.now)
                    $0.order.append(name)
                }
                try await Task.sleep(for: .milliseconds(20))
                state.withLock { $0.now -= 1 }
            }

            var peak: Int { state.withLock { $0.peak } }
            var order: [Swift.String] { state.withLock { $0.order } }
        }

        private static func run(
            _ registry: consuming Test::Test.Plan.Registry,
            concurrency: Test::Test.Runner.Concurrency = .automatic
        ) async -> (Test::Test.Runner.Result, Test::Test.Reporter.Spy) {
            let (reporter, spy) = Test::Test.Reporter.Spy.make()
            let result = await Test::Test.Runner(reporter: reporter).run(registry.finalize(), concurrency: concurrency)
            return (result, spy)
        }
    }
}

extension Test::Test.Runner.`Trait Tests` {
    @Test
    func `disabled and enabled if false skip the test and say why`() async {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("off"), modifiers: [.disabled("broken"), .bug("R-1")]) { expect(false) }
        registry.add(id: .stub("unmet"), modifiers: [.enabled(if: false, "no network")]) { expect(false) }
        registry.add(id: .stub("met"), modifiers: [.enabled(if: true), .tag("fast")]) { expect(true) }

        let (result, spy) = await Self.run(registry)

        #expect(result.passed == 1 && result.failed == 0 && result.skipped == 2)
        let reasons = spy.events.filter { $0.kind == .test.skipped }.compactMap { $0.reason?.plain }
        #expect(reasons.sorted() == ["broken", "no network"])
    }

    @Test
    func `a test over its time limit fails`() async {
        var registry = Test::Test.Plan.Registry()
        registry.add(
            id: .stub("slow"),
            modifiers: [.time(limit: .milliseconds(10))],
            body: .async { () async throws(Test::Test.Body.Error) in
                do { try await Task.sleep(for: .seconds(30)) } catch {}
            }
        )
        registry.add(id: .stub("quick"), modifiers: [.time(limit: .seconds(30)), .exclusive]) { expect(true) }

        let (result, spy) = await Self.run(registry)

        #expect(result.passed == 1 && result.failed == 1)
        #expect(spy.events.contains { $0.kind == .issueRecorded })
    }

    @Test
    func `tests of one exclusive group do not overlap`() async {
        let occupancy = Occupancy()
        var registry = Test::Test.Plan.Registry()
        for (name, modifier) in [("a", Test::Test.Trait.Collection.Modifier.exclusive), ("b", .exclusive), ("c", .exclusive(group: Test::Test.Trait.Exclusive.globalGroup))] {
            registry.add(
                id: .stub(name),
                modifiers: [modifier],
                body: .async { () async throws(Test::Test.Body.Error) in
                    do { try await occupancy.enter(name) } catch {}
                }
            )
        }

        let (result, _) = await Self.run(registry)

        #expect(result.passed == 3)
        #expect(occupancy.peak == 1)
    }

    @Test(arguments: [(Test::Test.Runner.Concurrency.serial, 1), (.limited(2), 2)])
    func `concurrency bounds how many tests run at once`(concurrency: Test::Test.Runner.Concurrency, bound: Int) async {
        let occupancy = Occupancy()
        var registry = Test::Test.Plan.Registry()
        for name in ["c", "a", "b", "d"] {
            registry.add(
                id: .stub(name),
                body: .async { () async throws(Test::Test.Body.Error) in
                    do { try await occupancy.enter(name) } catch {}
                }
            )
        }

        let (result, _) = await Self.run(registry, concurrency: concurrency)

        #expect(result.passed == 4)
        #expect(occupancy.peak <= bound)
        if bound == 1 { #expect(occupancy.order == ["a", "b", "c", "d"]) }
    }
}

extension Test::Test.Runner.`Trait Tests` {
    @Test(arguments: [0, -1, Int.min])
    func `a limit below one still runs every test, one at a time`(limit: Int) async {
        let occupancy = Occupancy()
        var registry = Test::Test.Plan.Registry()
        for name in ["a", "b"] {
            registry.add(
                id: .stub(name),
                body: .async { () async throws(Test::Test.Body.Error) in
                    do { try await occupancy.enter(name) } catch {}
                }
            )
        }

        let (result, _) = await Self.run(registry, concurrency: .limited(limit))

        #expect(result.passed == 2)
        #expect(occupancy.peak == 1)
    }

    @Test(arguments: [Swift.Duration.seconds(Int64.max), Swift.Duration(attoseconds: .max)])
    func `a time limit longer than any run is no limit`(limit: Swift.Duration) async {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("quick"), modifiers: [.time(limit: limit)]) { expect(true) }

        let (result, _) = await Self.run(registry)

        #expect(result == .init(passed: 1, failed: 0, skipped: 0))
    }

    @Test
    func `a warm-up count below zero runs no warm-up`() async {
        let runs = Mutex(0)
        var registry = Test::Test.Plan.Registry()
        let modifier = Test::Test.Trait.Collection.Modifier {
            var configuration = Test::Test.Benchmark.Configuration(iteration: .init(count: 3))
            configuration.iteration.warmup = -1
            $0.timed = configuration
        }
        registry.add(id: .stub("timed"), modifiers: [modifier]) { runs.withLock { $0 += 1 } }

        let (result, _) = await Self.run(registry)

        #expect(result.passed == 1)
        #expect(runs.withLock { $0 } == 3)
    }

    @Test(arguments: ["timed", "timeLimit", "exclusive", "snapshot"])
    func `a scope for a test without its trait only runs the test`(id: Swift.String) async throws {
        let provider = try #require(
            [Test::Test.Trait.Scope.Provider.timed, .timeLimit, .exclusive, .snapshot].first { $0.id == id }
        )
        let runs = Mutex(0)

        try await provider.provide(.stub("plain"), Test::Test.Trait.Collection()) { runs.withLock { $0 += 1 } }

        #expect(runs.withLock { $0 } == 1)
    }

    @Test
    func `the time between two readings of the clock is exact up to the last reading`() {
        let first = Clock::Clock.Continuous.Instant(offset: .zero)
        let last = Clock::Clock.Continuous.Instant(offset: Swift.Duration(attoseconds: .max))

        #expect(first.duration(to: last) == Swift.Duration(attoseconds: .max))
        #expect(last.duration(to: first) == Swift.Duration(attoseconds: -.max))
        #expect(last.duration(to: last) == .zero)
    }
}
