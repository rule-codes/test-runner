#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Test
    import Test_Runner_Dependency
    import Testing

    extension Allocations {
        private static let counter = Test.Snapshot.Counter()

        @Test
        func `Test.Snapshot.Counter.Key.liveValue by hand`() {
            Self.record("Test.Snapshot.Counter.Key.liveValue", expected: 1) { Benchmark.consume(Test.Snapshot.Counter.Key.liveValue) }
        }

        @Test
        func `Test.Snapshot.Counter.Key.testValue by hand`() {
            Self.record("Test.Snapshot.Counter.Key.testValue", expected: 1) { Benchmark.consume(Test.Snapshot.Counter.Key.testValue) }
        }

        @Test
        func `Test.Snapshot.with(_:operation:) by hand`() {
            Self.record("Test.Snapshot.with(_: Counter, operation: () throws(E) -> T)", expected: 4) {
                Benchmark.consume(Test.Snapshot.with(Self.counter, operation: { 1 }) as Swift.Int)
            }
        }

        @Test
        func `Test.Snapshot.with(_:operation:) async by hand`() {
            Self.record("Test.Snapshot.with(_: Counter, operation: () async throws(E) -> T)", expected: 4) {
                Benchmark.consume(await Test.Snapshot.with(Self.counter, operation: { 1 }) as Swift.Int)
            }
        }
    }
#endif
