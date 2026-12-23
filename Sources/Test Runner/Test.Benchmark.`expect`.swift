public import Cardinal

extension Test.Benchmark {
    @discardableResult
    public static func expect<T>(
        lessThan threshold: Swift.Duration,
        warmup: Cardinal = 0,
        iterations: Cardinal = 10,
        metric: Metric = .median,
        operation: () -> T
    ) throws(Test.Error) -> (result: T, measurement: Measurement) {
        let (result, measurement) = Test.measure(
            warmup: warmup,
            iterations: iterations,
            operation: operation
        )

        let actualDuration = metric.extract(from: measurement)

        guard actualDuration <= threshold else {
            throw Test.Error.benchmarkFailed(
                .thresholdExceeded(
                    test: "",
                    metric: metric,
                    expected: threshold,
                    actual: actualDuration
                )
            )
        }

        return (result, measurement)
    }

    @discardableResult
    public static func expect<T>(
        lessThan threshold: Swift.Duration,
        warmup: Cardinal = 0,
        iterations: Cardinal = 10,
        metric: Metric = .median,
        operation: () async -> T
    ) async throws(Test.Error) -> (result: T, measurement: Measurement) {
        let (result, measurement) = await Test.measure(
            warmup: warmup,
            iterations: iterations,
            operation: operation
        )

        let actualDuration = metric.extract(from: measurement)

        guard actualDuration <= threshold else {
            throw Test.Error.benchmarkFailed(
                .thresholdExceeded(
                    test: "",
                    metric: metric,
                    expected: threshold,
                    actual: actualDuration
                )
            )
        }

        return (result, measurement)
    }
}

extension Test.Benchmark {
    public static func expect(
        current: Measurement,
        baseline: Measurement,
        tolerance: Double = 0.10,
        metric: Metric = .median
    ) throws(Test.Error) {
        let comparison = Test.Comparison(
            name: "",
            current: current,
            baseline: baseline,
            metric: metric
        )

        guard comparison.change <= tolerance else {
            throw Test.Error.benchmarkFailed(
                .regressionDetected(
                    test: "",
                    metric: metric,
                    baseline: comparison.values.baseline,
                    current: comparison.values.current,
                    regression: comparison.change,
                    tolerance: tolerance
                )
            )
        }
    }
}
