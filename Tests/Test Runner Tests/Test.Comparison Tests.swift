import Console
import Test_Runner_Test_Support
import Testing

enum `Test.Comparison Tests` {}

extension `Test.Comparison Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Test.Comparison Tests`.Test.Unit {
    @Test
    func `change is positive for regression`() {
        let baseline = Test::Test.Benchmark.Measurement(durations: [.milliseconds(100)])
        let current = Test::Test.Benchmark.Measurement(durations: [.milliseconds(200)])
        let comparison = Test::Test.Comparison(name: "test", current: current, baseline: baseline)
        #expect(comparison.change > 0)
    }

    @Test
    func `change is negative for improvement`() {
        let baseline = Test::Test.Benchmark.Measurement(durations: [.milliseconds(200)])
        let current = Test::Test.Benchmark.Measurement(durations: [.milliseconds(100)])
        let comparison = Test::Test.Comparison(name: "test", current: current, baseline: baseline)
        #expect(comparison.change < 0)
    }

    @Test
    func `isRegression true when current slower`() {
        let baseline = Test::Test.Benchmark.Measurement(durations: [.milliseconds(100)])
        let current = Test::Test.Benchmark.Measurement(durations: [.milliseconds(200)])
        let comparison = Test::Test.Comparison(name: "test", current: current, baseline: baseline)
        #expect(comparison.isRegression)
        #expect(!comparison.isImprovement)
    }

    @Test
    func `isImprovement true when current faster`() {
        let baseline = Test::Test.Benchmark.Measurement(durations: [.milliseconds(200)])
        let current = Test::Test.Benchmark.Measurement(durations: [.milliseconds(100)])
        let comparison = Test::Test.Comparison(name: "test", current: current, baseline: baseline)
        #expect(comparison.isImprovement)
        #expect(!comparison.isRegression)
    }

    @Test
    func `change computes correct percentage`() {
        let baseline = Test::Test.Benchmark.Measurement(durations: [.milliseconds(100)])
        let current = Test::Test.Benchmark.Measurement(durations: [.milliseconds(120)])
        let comparison = Test::Test.Comparison(name: "test", current: current, baseline: baseline)
        #expect(abs(comparison.change - 0.2) < 0.001)
    }

    @Test
    func `formatted produces non-empty string`() {
        let baseline = Test::Test.Benchmark.Measurement(durations: [.milliseconds(100)])
        let current = Test::Test.Benchmark.Measurement(durations: [.milliseconds(120)])
        let comparison = Test::Test.Comparison(name: "myTest", current: current, baseline: baseline)
        let formatted = comparison.formatted()
        #expect(!formatted.isEmpty)
        #expect(formatted.contains("myTest"))
    }
}

extension `Test.Comparison Tests`.Test.`Edge Case` {
    @Test
    func `identical measurements produce zero change`() {
        let measurement = Test::Test.Benchmark.Measurement(durations: [.milliseconds(100)]
        )
        let comparison = Test::Test.Comparison(
            name: "test",
            current: measurement,
            baseline: measurement
        )
        #expect(comparison.change == 0.0)
        #expect(!comparison.isRegression)
        #expect(!comparison.isImprovement)
    }
}

extension `Test.Comparison Tests`.Test.Unit {
    @Test(arguments: [
        (
            100, 125,
            """
            🔴 sorts
                Baseline: 100 ms
                Current:  125 ms
                Change:   ↑ 25.0%
            """
        ),
        (
            100, 50,
            """
            🟢 sorts
                Baseline: 100 ms
                Current:  50 ms
                Change:   ↓ 50.0%
            """
        ),
        (
            100, 100,
            """
            🟢 sorts
                Baseline: 100 ms
                Current:  100 ms
                Change:   ↓ 0.0%
            """
        ),
    ])
    func `a comparison is written with its direction and size`(baseline: Int, current: Int, text: Swift.String) {
        let comparison = Test::Test.Comparison(name: "sorts", current: .with([current]), baseline: .with([baseline]))
        #expect(ECMA.`48`.Control.stripping(comparison.formatted()) == text)
    }

    @Test
    func `the metric chooses the value that is compared`() {
        let comparison = Test::Test.Comparison(name: "sorts", current: .with([1, 2, 9]), baseline: .with([3, 4, 5]), metric: .max)
        #expect(comparison.values == (current: .milliseconds(9), baseline: .milliseconds(5)))
        #expect(comparison.isRegression)
    }
}

extension `Test.Comparison Tests`.Test.`Edge Case` {
    @Test
    func `a baseline of zero gives no change`() {
        #expect(Test::Test.Comparison(name: "sorts", current: .with([1]), baseline: .with([0])).change == 0)
    }
}
