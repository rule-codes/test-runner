public import Cardinal
import Product_Macro
public import Sample
public import Time

extension Test.History {
    @Memberwise
    @frozen public struct Record {
        public let timestamp: Time::Time.Instant

        public let test: Test.ID

        public let metric: Test.Benchmark.Metric

        public let value: Swift.Duration

        public let measurement: Test.Benchmark.Measurement

        public let environment: Test.Environment

        public let coefficientOfVariation: Double?

        public let outliers: Cardinal?
    }
}

extension Test.History.Record: Swift.Equatable {}
