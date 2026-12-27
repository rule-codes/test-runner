import Cardinal
import Test_Runner_Test_Support
import Testing

extension Test::Test.Environment {
    @Suite
    struct `Environment Tests` {
        @Suite struct Unit {}
    }
}

extension Test::Test.Environment.`Environment Tests`.Unit {
    @Test
    func `capture Returns Non Zero Values`() {
        let env = Test::Test.Environment.capture()
        #expect(!env.architecture.isEmpty)
        #expect(env.processors.physical > 0)
        #expect(env.processors.logical > 0)
        #expect(env.memoryBytes > 0)
        #expect(!env.version.system.isEmpty)
        #expect(!env.version.swift.isEmpty)
    }

    @Test
    func `optimization Matches Build Configuration`() {
        let opt = Test::Test.Environment.Optimization.current
        #if DEBUG
            #expect(opt == .debug)
        #else
            #expect(opt == .release)
        #endif
    }
}

extension Test::Test.Environment.`Environment Tests`.Unit {
    @Test
    func `fingerprint Contains Architecture`() {
        let env = Test::Test.Environment.capture()
        #expect(env.fingerprint.contains(env.architecture))
    }

    @Test
    func `fingerprint Contains Optimization`() {
        let env = Test::Test.Environment.capture()
        #expect(env.fingerprint.contains(env.optimization.rawValue))
    }
}

extension Test::Test.Environment.`Environment Tests`.Unit {
    @Test(arguments: [(false, false, "x-4c-debug"), (true, false, "x-4c-debug-nnbd"), (false, true, "x-4c-debug-sms"), (true, true, "x-4c-debug-nnbd-sms")])
    func `the fingerprint names the features that are on`(nonsending: Bool, strict: Bool, expected: Swift.String) {
        let environment = Test::Test.Environment(
            architecture: "x",
            processors: .init(physical: 4, logical: 8),
            memoryBytes: 1,
            version: .init(system: "o", swift: "6"),
            optimization: .debug,
            features: .init(nonisolatedNonsendingByDefault: nonsending, strictMemorySafety: strict)
        )

        #expect(environment.fingerprint == expected)
    }

    @Test
    func `the current features are those this package is built with`() {
        #expect(Test::Test.Environment.Features.current == .init(nonisolatedNonsendingByDefault: true, strictMemorySafety: true))
    }
}
