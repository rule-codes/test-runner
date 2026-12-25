#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Test
    import Test_Runner_Dependency
    import Test_Runner_Test_Support
    import Testing

    extension Allocations {
        private static let attachment = Test::Test.Attachment(name: "a", string: "a")
        private static let attachments = Test::Test.Attachment.Collector(observer: { _ in })
        private static let expectations = Test::Test.Expectation.Collector()

        @Test
        func `Test.Attachment.record(_:) by hand`() {
            Self.record("Test.Attachment.record(_:)", expected: 1) { Test::Test.Attachment.record(Self.attachment) }
        }

        @Test
        func `Test.Attachment.with(_:operation:) by hand`() {
            Self.record("Test.Attachment.with(_:operation:)", expected: 3) {
                await Test::Test.Attachment.with(Self.attachments) { () async in }
            }
        }

        @Test
        func `Test.Expectation.Collector.record(_:) by hand`() {
            Self.record("Test.Expectation.Collector.record(_:)", expected: 1) {
                Test::Test.Expectation.Collector().record(Test::Test.Expectation.passing(sourceCode: "a", at: .init(fileID: "a", position: .init(line: 1, column: 1))))
            }
        }

        @Test
        func `Test.Expectation.Collector.with of a synchronous operation by hand`() {
            Self.record("Test.Expectation.Collector.with(_: Test.Expectation.Collector, operation: () throws(E) -> T)", expected: 2) {
                Test::Test.Expectation.Collector.with(Self.expectations) {}
            }
        }

        @Test
        func `Test.Expectation.Collector.with of an asynchronous operation by hand`() {
            Self.record("Test.Expectation.Collector.with(_: Test.Expectation.Collector, operation: () async throws(E) -> T)", expected: 3) {
                await Test::Test.Expectation.Collector.with(Self.expectations) { () async in }
            }
        }

        @Test
        func `Test.Snapshot.with(_:operation:) by hand`() {
            Self.record("Test.Snapshot.with(_:operation:)", expected: 5) {
                await Test::Test.Snapshot.with(.default) { () async in }
            }
        }
    }
#endif
