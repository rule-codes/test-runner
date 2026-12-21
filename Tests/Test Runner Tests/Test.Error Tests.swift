import Test_Runner_Test_Support
import Testing

enum `Test.Error Tests` {}

extension `Test.Error Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
    }
}

extension `Test.Error Tests`.Test.Unit {
    @Test
    func `benchmarkFailed thresholdExceeded description contains test name`() {
        let error = Test::Test.Error.benchmarkFailed(
            .thresholdExceeded(
                test: "myTest",
                metric: .median,
                expected: .milliseconds(10),
                actual: .milliseconds(20)
            )
        )
        #expect(error.description.contains("myTest"))
    }

    @Test
    func `benchmarkFailed regressionDetected description contains tolerance`() {
        let error = Test::Test.Error.benchmarkFailed(
            .regressionDetected(
                test: "myTest",
                metric: .median,
                baseline: .milliseconds(10),
                current: .milliseconds(15),
                regression: 0.5,
                tolerance: 0.1
            )
        )
        #expect(error.description.contains("tolerance"))
    }

    @Test
    func `allocationLimitExceeded description contains limit`() {
        let error = Test::Test.Error.allocationLimitExceeded(
            test: "myTest",
            limit: 1024,
            actual: 2048
        )
        #expect(error.description.contains("myTest"))
    }

    @Test
    func `memoryLeakDetected description contains net allocations`() {
        let error = Test::Test.Error.memoryLeakDetected(
            test: "myTest",
            netAllocations: 5,
            netBytes: 512
        )
        #expect(error.description.contains("5"))
    }

    @Test
    func `peakMemoryExceeded description contains limit`() {
        let error = Test::Test.Error.peakMemoryExceeded(
            test: "myTest",
            limit: 1024,
            actual: 2048
        )
        #expect(error.description.contains("myTest"))
    }
}
