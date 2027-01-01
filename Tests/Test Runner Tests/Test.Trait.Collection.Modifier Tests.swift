import Standard_Library_Extensions_Test_Support
import Test_Runner_Apple_Testing_Bridge
import Test_Runner_Dependency
import Test_Runner_Test_Support
import Testing

extension Test::Test.Trait.Collection.Modifier {
    @Suite(.hang)
    struct `Modifier Tests` {
        private struct Failure: Swift.Error {}
    }
}

extension Test::Test.Trait.Collection.Modifier.`Modifier Tests` {
    @Test
    func `snapshots provides its configuration to the test it scopes`() async throws {
        let test = try #require(Testing.Test.current)
        try await Test::Test.Trait.Collection.Modifier.snapshots(record: .all)
            .provideScope(for: test, testCase: nil) {
                #expect(Test::Test.Snapshot.Configuration.current?.recording == .all)
            }
        #expect(Test::Test.Snapshot.Configuration.current == nil)
    }

    @Test
    func `a suite's modifier applies to its nested suites too`() {
        #expect(Test::Test.Trait.Collection.Modifier.serialized.isRecursive)
    }

    @Test
    func `a modifier without a configuration provides none`() async throws {
        let test = try #require(Testing.Test.current)
        try await confirmation { ran in
            try await Test::Test.Trait.Collection.Modifier.serialized
                .provideScope(for: test, testCase: nil) {
                    #expect(Test::Test.Snapshot.Configuration.current == nil)
                    ran()
                }
        }
    }

    @Test
    func `the error of the scoped test is rethrown`() async throws {
        let test = try #require(Testing.Test.current)
        await #expect(throws: Failure.self) {
            try await Test::Test.Trait.Collection.Modifier.snapshots(record: .never)
                .provideScope(for: test, testCase: nil) { throw Failure() }
        }
    }

    @Test
    func `a timed modifier hands on what it was given`() {
        let modifiers: [Test::Test.Trait.Collection.Modifier] = [
            .timed(iterations: 7, warmup: 2, threshold: .seconds(1), metric: .p95, baselineTolerance: 0.5, allocations: .tracked)
        ]
        #expect(
            Test::Test.Trait.Collection(modifiers: modifiers).timed
                == .init(
                    iteration: .init(count: 7, warmup: 2),
                    evaluation: .init(threshold: .seconds(1), metric: .p95, baselineTolerance: 0.5, trackAllocations: true)
                )
        )
        #expect(Test::Test.Trait.Collection(modifiers: [.timed()]).timed?.evaluation.trackAllocations == false)
    }
}
