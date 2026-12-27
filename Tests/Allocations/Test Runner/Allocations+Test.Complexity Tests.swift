#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Test
    import Test_Runner
    import Testing

    extension Allocations {
        private static let points: [(size: Int, metric: Swift.Duration)] = [100, 300, 1_000, 3_000, 10_000].map { n in
            (size: n, metric: Swift.Duration.seconds(1e-8 * Double(n)))
        }
        private static let evidence = Test::Test.Benchmark.Complexity.evidence(
            from: Self.points,
            classes: [.constant, .logarithmic, .linear, .linearithmic, .quadratic, .cubic]
        )
        private static let complexity = Test::Test.Complexity.classify(Self.evidence)
        private static let complexityDiagnostic = Test::Test.Complexity.Diagnostic(
            result: Self.complexity,
            points: Self.points,
            metric: .median,
            policy: .default
        )
        private static let durations: [Swift.Duration] = (0..<10).map { .seconds(10 + $0) }
        private static let measurement = Test::Test.Benchmark.Measurement(durations: Self.durations)
        private static let environment = Test::Test.Environment.capture()
        private static let trend = Test::Test.Benchmark.Trend(mannKendall: Self.durations)
        private static let name = Test::Test.Diagnostic.Name(test: "a", qualified: "a")
        private static let diagnostic = Test::Test.Diagnostic(
            name: Self.name,
            metric: .median,
            measurement: Self.measurement,
            environment: Self.environment,
            coefficientOfVariation: nil,
            medianAbsoluteDeviation: nil,
            outliers: nil,
            trend: Self.trend,
            threshold: nil,
            allocations: nil
        )

        @Test
        func `Test.Complexity.Baseline.init(result:) by hand`() {
            Self.record("Test.Complexity.Baseline.init(result:)", expected: 0) {
                Benchmark.consume(Test::Test.Complexity.Baseline(result: Self.complexity))
            }
        }

        @Test
        func `Test.Complexity.Diagnostic.init by hand`() {
            Self.record("Test.Complexity.Diagnostic.init(result:points:metric:policy:baselineComparison:)", expected: 0) {
                Benchmark.consume(
                    Test::Test.Complexity.Diagnostic(result: Self.complexity, points: Self.points, metric: .median, policy: .default)
                )
            }
        }

        @Test
        func `Test.Complexity.Diagnostic.formatted() by hand`() {
            Self.record("Test.Complexity.Diagnostic.formatted()", expected: 48) {
                Benchmark.consume(Self.complexityDiagnostic.formatted())
            }
        }

        @Test
        func `Test.Complexity.Diagnostic.json() by hand`() {
            Self.record("Test.Complexity.Diagnostic.json()", expected: 72) { Benchmark.consume(Self.complexityDiagnostic.json()) }
        }

        @Test
        func `Test.Complexity.Result.init by hand`() {
            Self.record("Test.Complexity.Result.init(evidence:best:confidence:ambiguousWith:reasons:)", expected: 0) {
                Benchmark.consume(
                    Test::Test.Complexity.Result(
                        evidence: Self.evidence,
                        best: nil,
                        confidence: .high,
                        ambiguousWith: [],
                        reasons: []
                    )
                )
            }
        }

        @Test
        func `Test.Complexity.Result.isCompatible(with:) by hand`() {
            Self.record("Test.Complexity.Result.isCompatible(with:)", expected: 0) {
                Benchmark.consume(Self.complexity.isCompatible(with: .linear))
            }
        }

        @Test
        func `Test.Complexity.Result.isNoWorseThan(_:) by hand`() {
            Self.record("Test.Complexity.Result.isNoWorseThan(_:)", expected: 0) {
                Benchmark.consume(Self.complexity.isNoWorseThan(.linear))
            }
        }

        @Test
        func `Test.Complexity.classify(_:under:) by hand`() {
            Self.record("Test.Complexity.classify(_:under:)", expected: 5) {
                Benchmark.consume(Test::Test.Complexity.classify(Self.evidence))
            }
        }

        @Test
        func `Test.Complexity.sizes(from:through:factor:) by hand`() {
            Self.record("Test.Complexity.sizes(from:through:factor:)", expected: 2) {
                Benchmark.consume(Test::Test.Complexity.sizes(from: 10, through: 1_000, factor: 10))
            }
        }

        @Test
        func `Test.Diagnostic.init by hand`() {
            Self.record(
                "Test.Diagnostic.init(name:metric:measurement:environment:coefficientOfVariation:medianAbsoluteDeviation:outliers:trend:threshold:allocations:baseline:comparison:historyAnalysis:)",
                expected: 0
            ) {
                Benchmark.consume(
                    Test::Test.Diagnostic(
                        name: Self.name,
                        metric: .median,
                        measurement: Self.measurement,
                        environment: Self.environment,
                        coefficientOfVariation: nil,
                        medianAbsoluteDeviation: nil,
                        outliers: nil,
                        trend: Self.trend,
                        threshold: nil,
                        allocations: nil
                    )
                )
            }
        }

        @Test
        func `Test.Diagnostic.formatted() by hand`() {
            Self.record("Test.Diagnostic.formatted()", expected: 50) { Benchmark.consume(Self.diagnostic.formatted()) }
        }

        @Test
        func `Test.Diagnostic.exceedanceFactor by hand`() {
            Self.record("Test.Diagnostic.exceedanceFactor", expected: 0) { Benchmark.consume(Self.diagnostic.exceedanceFactor) }
        }

        @Test
        func `Test.Diagnostic.json() by hand`() {
            Self.record("Test.Diagnostic.json()", expected: 61) { Benchmark.consume(Self.diagnostic.json()) }
        }

        @Test
        func `Test.Diagnostic.Collector.append(_:) by hand`() {
            Self.record("Test.Diagnostic.Collector.append(_:)", expected: 2) {
                let collector = Test::Test.Diagnostic.Collector()
                await collector.append(Self.diagnostic)
                Benchmark.consume(collector)
            }
        }

        @Test
        func `Test.Diagnostic.summary(_:) by hand`() {
            Self.record("Test.Diagnostic.summary(_:)", expected: 28) { Test::Test.Diagnostic.summary([Self.diagnostic]) }
        }
    }
#endif
