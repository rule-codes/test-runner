import Test_Runner_Apple_Testing_Bridge
import Test_Runner_Dependency
import Test_Runner_Test_Support
import Testing

extension Test::Test.Trait.Collection.Modifier {
    @Suite(.timeLimit(.minutes(1)))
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
        try await Test::Test.Trait.Collection.Modifier.serialized
            .provideScope(for: test, testCase: nil) {
                #expect(Test::Test.Snapshot.Configuration.current == nil)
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
}
