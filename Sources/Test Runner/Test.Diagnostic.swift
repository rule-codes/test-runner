public import Cardinal
import Console
public import Kernel_Memory_Allocation
import Product_Macro
public import Sample
import Tagged
import Time

extension Test {
    @Memberwise
    @frozen public struct Diagnostic {
        public let name: Name

        public let metric: Test.Benchmark.Metric

        public let measurement: Test.Benchmark.Measurement

        public let environment: Test.Environment

        public let coefficientOfVariation: Double?

        public let medianAbsoluteDeviation: Swift.Duration?

        public let outliers: Cardinal?

        public let trend: Test.Benchmark.Trend

        public let threshold: Swift.Duration?

        public let allocations: [Memory.Allocation.Statistics.Delta]?

        @Default(nil)
        public let baseline: Test.Benchmark.Measurement?

        @Default(nil)
        public let comparison: Test.Comparison?

        @Default(nil)
        public let historyAnalysis: Test.History.Analysis?
    }
}

extension Test.Diagnostic {
    public var exceedanceFactor: Double? {
        let value = metric.extract(from: measurement)
        guard let threshold, value > threshold else { return nil }
        return value.in.seconds / threshold.in.seconds
    }
}

extension Test.Diagnostic {
    public func formatted() -> Swift.String {
        var text = _heading
        text += _distribution
        text += _trend
        if let comparison { text += Self._section(comparison) }
        if let historyAnalysis { text += Self._section(historyAnalysis) }
        text += Self._section(environment)
        return text
    }

    private var _heading: Swift.String {
        let actual = Test.Rendering.duration(metric.extract(from: measurement))
        guard let threshold, let factor = exceedanceFactor else {
            return """
                \(Test.Rendering.styled("PERFORMANCE MEASUREMENT", .success))
                  Test:     \(name.qualified)
                  Metric:   \(metric)
                  Value:    \(actual)
                """
        }
        return """
            \(Test.Rendering.styled("PERFORMANCE THRESHOLD EXCEEDED", .error))
              Test:     \(name.qualified)
              Metric:   \(metric)
              Expected: < \(Test.Rendering.duration(threshold))
              Actual:   \(actual)
              Factor:   \(Test.Rendering.styled("\(Test.Rendering.number(factor, digits: 2))x threshold", .error))
            """
    }

    private var _distribution: Swift.String {
        let m = measurement
        var text = """


              Distribution:
                Median: \(Test.Rendering.duration(m.median))  Mean: \(Test.Rendering.duration(m.mean))  StdDev: \(Test.Rendering.duration(m.deviation.standard))
            """
        if let cv = coefficientOfVariation {
            let label =
                if cv <= 5.0 {
                    Test.Rendering.styled("STABLE - result is trustworthy", .success)
                } else if cv <= 10.0 {
                    Test.Rendering.styled("MODERATE - consider more iterations", .warning)
                } else {
                    Test.Rendering.styled("NOISY - result may be unreliable", .error)
                }
            text += "\n    CV:     \(Test.Rendering.number(cv, digits: 2))% (\(label))"
        }
        text += """

                Min:    \(Test.Rendering.duration(m.min))  Max: \(Test.Rendering.duration(m.max))
                p95:    \(Test.Rendering.duration(m.p95))  p99: \(Test.Rendering.duration(m.p99))
            """
        if let mad = medianAbsoluteDeviation {
            let outliers = outliers.map { "\($0) of \(m.durations.count)" } ?? "?"
            text += "\n    MAD:    \(Test.Rendering.duration(mad))   Outliers: \(outliers)"
        }
        return text
    }

    private var _trend: Swift.String {
        let label =
            switch trend.interpretation {
            case .increasing: Test.Rendering.styled("INCREASING - possible thermal throttle", .error)
            case .decreasing: Test.Rendering.styled("DECREASING - possible caching/warmup effect", .warning)
            default: "NO TREND - not thermal throttle"
            }
        return """


              Trend:
                Mann-Kendall Z: \(Test.Rendering.number(trend.z, digits: 2)) (\(label))
            """
    }

    private static func _section(_ comparison: Test.Comparison) -> Swift.String {
        let percent = Test.Rendering.number(comparison.change * 100.0, digits: 2)
        let change =
            if comparison.isRegression {
                Test.Rendering.styled("REGRESSION +\(percent)%", .error)
            } else if comparison.isImprovement {
                Test.Rendering.styled("IMPROVEMENT \(percent)%", .success)
            } else {
                "NO CHANGE"
            }
        return """


              Baseline Comparison:
                Baseline: \(Test.Rendering.duration(comparison.values.baseline))
                Current:  \(Test.Rendering.duration(comparison.values.current))
                Change:   \(change)
            """
    }

    private static func _section(_ history: Test.History.Analysis) -> Swift.String {
        let label =
            switch history.trend.interpretation {
            case .increasing: Test.Rendering.styled("DEGRADING over time", .error)
            case .decreasing: Test.Rendering.styled("IMPROVING over time", .success)
            default: "STABLE across runs"
            }
        return """


              History (\(history.records) runs):
                Cross-run Z:  \(Test.Rendering.number(history.trend.z, digits: 2)) (\(label))
                Earliest:     \(Test.Rendering.duration(history.earliest))
                Latest:       \(Test.Rendering.duration(history.latest))
                Overall:      \(Test.Rendering.number(history.overallChange * 100.0, digits: 2))%
            """
    }

    private static func _section(_ environment: Test.Environment) -> Swift.String {
        let gigabytes = Double(Swift.UInt(environment.memoryBytes)) / (1024.0 * 1024.0 * 1024.0)
        let flags =
            switch (environment.features.nonisolatedNonsendingByDefault, environment.features.strictMemorySafety) {
            case (true, true): "NonisolatedNonsendingByDefault=true, StrictMemorySafety=true"
            case (true, false): "NonisolatedNonsendingByDefault=true"
            case (false, true): "StrictMemorySafety=true"
            case (false, false): "none"
            }
        return """


              Environment:
                Architecture:  \(environment.architecture)
                CPU Cores:     \(environment.processors.physical) (physical) / \(environment.processors.logical) (logical)
                Memory:        \(Test.Rendering.number(gigabytes, digits: 0)) GB
                Swift:         \(environment.version.swift)
                Optimization:  \(environment.optimization.description)
                Feature Flags: \(flags)
                OS:            \(environment.version.system)
            """
    }
}

extension Test.Diagnostic {
    public func json() -> Swift.String {
        let m = measurement
        let factor = exceedanceFactor

        var json = """
            <!-- PERFORMANCE_DIAGNOSTIC_BEGIN -->
            {
              "test": \(Test.Rendering.json(name.test)),
            """
        if let suite = name.suite { json += "\n  \"suite\": \(Test.Rendering.json(suite))," }
        json += """

              "qualified_name": \(Test.Rendering.json(name.qualified)),
              "status": "\(factor == nil ? "PASS" : "THRESHOLD_EXCEEDED")",
              "metric": "\(metric)",
            """
        if let threshold { json += "\n  \"threshold\": \(threshold.in.seconds)," }
        json += "\n  \"actual\": \(metric.extract(from: m).in.seconds),"
        if let factor { json += "\n  \"factor\": \(Test.Rendering.json(factor, digits: 2))," }

        json += """

              "distribution": {
                "count": \(m.durations.count),
                "min": \(m.min.in.seconds),
                "median": \(m.median.in.seconds),
                "mean": \(m.mean.in.seconds),
                "max": \(m.max.in.seconds),
                "stddev": \(m.deviation.standard.in.seconds),
            """
        if let cv = coefficientOfVariation { json += "\n    \"cv\": \(Test.Rendering.json(cv, digits: 2))," }
        if let mad = medianAbsoluteDeviation { json += "\n    \"mad\": \(mad.in.seconds)," }
        json += """

                "p95": \(m.p95.in.seconds),
                "p99": \(m.p99.in.seconds),
                "outliers": \(outliers.map { "\($0)" } ?? "null")
              },
              "trend": {
                "mann_kendall_z": \(Test.Rendering.json(trend.z, digits: 2)),
                "interpretation": \(Test.Rendering.json(trend.interpretation.description))
              },
              "environment": {
                "arch": \(Test.Rendering.json(environment.architecture)),
                "physical_cores": \(environment.processors.physical),
                "logical_cores": \(environment.processors.logical),
                "memory_bytes": \(environment.memoryBytes),
                "swift_version": \(Test.Rendering.json(environment.version.swift)),
                "optimization": \(Test.Rendering.json(environment.optimization.description)),
                "feature_flags": {
                  "NonisolatedNonsendingByDefault": \(environment.features.nonisolatedNonsendingByDefault),
                  "StrictMemorySafety": \(environment.features.strictMemorySafety)
                },
                "os": \(Test.Rendering.json(environment.version.system))
              },
            """

        if let comparison {
            json += """

                  "baseline": {
                    "value": \(comparison.values.baseline.in.seconds),
                    "change": \(Test.Rendering.json(comparison.change, digits: 4)),
                    "is_regression": \(comparison.isRegression)
                  },
                """
        }

        if let history = historyAnalysis {
            json += """

                  "history": {
                    "record_count": \(history.records),
                    "mann_kendall_z": \(Test.Rendering.json(history.trend.z, digits: 2)),
                    "interpretation": \(Test.Rendering.json(history.trend.interpretation.description)),
                    "earliest_s": \(history.earliest.in.seconds),
                    "latest_s": \(history.latest.in.seconds),
                    "overall_change": \(Test.Rendering.json(history.overallChange, digits: 4))
                  },
                """
        }

        json += """

              "durations_seconds": [\(m.durations.map { Test.Rendering.json($0.in.seconds, digits: 6) }.joined(separator: ", "))]
            }
            <!-- PERFORMANCE_DIAGNOSTIC_END -->
            """
        return json
    }
}

extension Test.Diagnostic: Swift.Equatable {}
