import Console
import Formatter
public import Sample
import Time

extension Test {
    @frozen public struct Comparison {
        public let name: Swift.String
        public let current: Test.Benchmark.Measurement
        public let baseline: Test.Benchmark.Measurement
        public let metric: Test.Benchmark.Metric

        public init(
            name: Swift.String,
            current: Test.Benchmark.Measurement,
            baseline: Test.Benchmark.Measurement,
            metric: Test.Benchmark.Metric = .median
        ) {
            self.name = name
            self.current = current
            self.baseline = baseline
            self.metric = metric
        }
    }
}

extension Test.Comparison {
    public var values: (current: Swift.Duration, baseline: Swift.Duration) {
        (metric.extract(from: current), metric.extract(from: baseline))
    }

    public var change: Double {
        let comparison = Sample.Comparison(
            baseline: baseline.batch,
            current: current.batch,
            metric: metric,
            polarity: .lowerIsBetter
        )
        return comparison.change(using: .duration) ?? 0.0
    }

    public var isRegression: Bool { change > 0 }
    public var isImprovement: Bool { change < 0 }

    public func formatted() -> Swift.String {
        let change = change
        let (emoji, arrow, style) = change > 0 ? ("🔴", "↑", Console.Style.error) : ("🟢", "↓", .success)
        let percent = change.magnitude.formatted(Formatter::Formatter.Number(fractionDigits: 1, scale: .percent))
        let values = values

        return """
            \(emoji) \(Test.Rendering.styled(name, style))
                Baseline: \(Test.Rendering.duration(values.baseline))
                Current:  \(Test.Rendering.duration(values.current))
                Change:   \(Test.Rendering.styled("\(arrow) \(percent)", style))
            """
    }
}

extension Test.Comparison: Swift.Equatable {}
