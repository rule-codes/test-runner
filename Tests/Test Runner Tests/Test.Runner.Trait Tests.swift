import Standard_Library_Extensions_Test_Support
import Synchronization
import Test_Runner_Dependency
import Test_Runner_Test_Support
import Testing
import Time

@testable import Test_Runner

extension Test::Test.Runner {
    @Suite(.hang, .bug("https://github.com/rule-codes/Issues/issues/430"))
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
                let never = AsyncStream<Void>.makeStream()
                for await _ in never.stream {}
                withExtendedLifetime(never.continuation) {}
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

extension Test::Test.Runner.`Trait Tests` {
    private static func suite(_ name: Swift.String, _ modifiers: [Test::Test.Trait.Collection.Modifier] = []) -> Test::Test.Suite.Registration {
        .init(id: .init(module: "TestModule", suite: name, name: "", sourceLocation: .stub()), modifiers: modifiers)
    }

    @Test
    func `a suite starts, holds the events of its tests and ends failed when one of them fails`() async throws {
        var registry = Test::Test.Plan.Registry()
        registry.add(suite: Self.suite("Good"))
        registry.add(suite: Self.suite("Bad"))
        registry.add(suite: Self.suite("Empty"))
        registry.add(id: .stub("a", suite: "Good"), body: .sync { expect(true) })
        registry.add(id: .stub("b", suite: "Bad"), body: .sync { expect(true) })
        registry.add(id: .stub("c", suite: "Bad"), body: .sync { expect(false) })

        let (result, spy) = await Self.run(registry)

        #expect(result == .init(passed: 2, failed: 1, skipped: 0))
        var results: [Swift.String: Test::Test.Event.Result] = [:]
        for event in spy.events where event.kind == .test.ended {
            if let id = event.id, id.name.isEmpty, let suite = id.suite { results[suite] = event.result }
        }
        #expect(results == ["Good": .passed, "Bad": .failed, "Empty": .passed])
        let good = try #require(spy.events.first { $0.kind == .test.started && $0.id?.suite == "Good" && $0.id?.name.isEmpty == true })
        let test = try #require(spy.events.first { $0.kind == .test.started && $0.id?.name == "a" })
        #expect(test.parent == good.identifier)
    }

    @Test
    func `a disabled suite is skipped with its tests`() async {
        var registry = Test::Test.Plan.Registry()
        registry.add(suite: Self.suite("Off", [.disabled("later")]))
        registry.add(id: .stub("a", suite: "Off"), body: .sync { expect(false) })

        let (result, spy) = await Self.run(registry)

        #expect(result == .init(passed: 0, failed: 0, skipped: 1))
        #expect(spy.events.first { $0.kind == .test.skipped }?.reason?.plain == "later")
    }

    @Test
    func `a serialized suite runs its tests one after another, by their place in the source`() async {
        let occupancy = Occupancy()
        var registry = Test::Test.Plan.Registry()
        registry.add(suite: Self.suite("Serial", [.serialized]))
        for (name, line) in [("a", 30), ("b", 10), ("d", 20), ("c", 20)] as [(Swift.String, Text.Line.Number)] {
            registry.add(
                id: .init(module: "TestModule", suite: "Serial", name: name, sourceLocation: .stub(line: line)),
                body: .async { () async throws(Test::Test.Body.Error) in
                    do { try await occupancy.enter(name) } catch {}
                }
            )
        }

        let (result, _) = await Self.run(registry)

        #expect(result.passed == 4)
        #expect(occupancy.peak == 1)
        #expect(occupancy.order == ["b", "c", "d", "a"])
    }

    @Test
    func `an empty plan runs nothing, and the actions after a run still run in order`() async {
        let order = Mutex<[Int]>([])
        let (reporter, spy) = Test::Test.Reporter.Spy.make()
        var runner = Test::Test.Runner(reporter: reporter)
        runner.postRunActions = [{ order.withLock { $0.append(1) } }, { order.withLock { $0.append(2) } }]

        let result = await runner.run(Test::Test.Plan.Registry().finalize())

        #expect(result == .init(passed: 0, failed: 0, skipped: 0))
        #expect(order.withLock { $0 } == [1, 2])
        #expect(spy.events.contains { $0.kind == .run.ended })
    }

    @Test(arguments: [Test::Test.Trait.Collection.Modifier.exclusive(group: "failing"), .time(limit: .seconds(3600))])
    func `a test that throws fails inside its scope, and the scope is free again`(modifier: Test::Test.Trait.Collection.Modifier) async {
        struct Broken: Swift.Error {}
        for _ in 0..<2 {
            var registry = Test::Test.Plan.Registry()
            registry.add(id: .stub("throws"), modifiers: [modifier]) { () throws(Broken) in throw Broken() }

            let (result, spy) = await Self.run(registry)

            #expect(result.failed == 1)
            let caught = spy.events.contains { event in
                if case .errorCaught(_, let description)? = event.issue?.kind { description.plain.contains("Broken") } else { false }
            }
            #expect(caught)
        }
    }

    @Test
    func `a failed requirement of an async test is one issue, not a caught error too`() async {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("requires")) { @Sendable () async throws(Test::Test.Requirement.Failed) in try require(false, "needed") }

        let (result, spy) = await Self.run(registry)

        #expect(result.failed == 1)
        #expect(spy.events.count { $0.kind == .issueRecorded } == 1)
    }

    @Test
    func `the scope of the snapshots runs the test once, under the configuration of its trait`() async throws {
        let recordings = Mutex<[Test::Test.Snapshot.Recording?]>([])
        let traits = Test::Test.Trait.Collection(modifiers: [.snapshots(record: .failed)])

        try await Test::Test.Trait.Scope.Provider.snapshot.provide(.stub("scoped"), traits) {
            recordings.withLock { $0.append(Test::Test.Snapshot.Configuration.current?.recording) }
        }

        #expect(recordings.withLock { $0 } == [.failed])
    }
}
