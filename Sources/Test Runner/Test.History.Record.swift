public import Cardinal
public import Sample
public import Time

extension Test.History {
    @frozen public struct Record: Sendable {
        public let timestamp: Time::Time.Instant

        public let test: Test.ID

        public let metric: Test.Benchmark.Metric

        public let value: Swift.Duration

        public let measurement: Test.Benchmark.Measurement

        public let environment: Test.Environment

        public let coefficientOfVariation: Double?

        public let outliers: Cardinal?

        public init(
            timestamp: Time::Time.Instant,
            test: Test.ID,
            metric: Test.Benchmark.Metric,
            value: Swift.Duration,
            measurement: Test.Benchmark.Measurement,
            environment: Test.Environment,
            coefficientOfVariation: Double?,
            outliers: Cardinal?
        ) {
            self.timestamp = timestamp
            self.test = test
            self.metric = metric
            self.value = value
            self.measurement = measurement
            self.environment = environment
            self.coefficientOfVariation = coefficientOfVariation
            self.outliers = outliers
        }
    }
}
