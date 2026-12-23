import Synchronization
import Test_Runner_Test_Support
import Testing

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
