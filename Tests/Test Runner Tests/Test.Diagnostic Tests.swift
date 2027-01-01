import Console
import JSON
import Standard_Library_Extensions_Test_Support
import Test_Runner_Test_Support
import Testing

enum `Test.Diagnostic Tests` {}

extension `Test.Diagnostic Tests` {
    @Suite(.hang)
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Test.Diagnostic Tests`.Test {
    static func diagnostic(
        name: Test::Test.Diagnostic.Name = .init(test: "sorts", qualified: "Sorting.sorts"),
        seconds: [Int] = [2, 4, 6],
        environment: Test::Test.Environment = JSON.`JSON Tests`.environment,
        variation: Double? = nil,
        absoluteDeviation: Swift.Duration? = nil,
        trend: Test::Test.Benchmark.Trend = .init(z: 0, interpretation: .none),
        threshold: Swift.Duration? = nil,
        baseline: [Int]? = nil,
        history: Test::Test.History.Analysis? = nil
    ) -> Test::Test.Diagnostic {
        let measurement = Test::Test.Benchmark.Measurement(durations: seconds.map { .seconds($0) })
        return Test::Test.Diagnostic(
            name: name,
            metric: .median,
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: variation,
            medianAbsoluteDeviation: absoluteDeviation,
            outliers: nil,
            trend: trend,
            threshold: threshold,
            allocations: nil,
            comparison: baseline.map {
                .init(name: "sorts", current: measurement, baseline: .init(durations: $0.map { .seconds($0) }))
            },
            historyAnalysis: history
        )
    }

    static let complete: Test::Test.Diagnostic = {
        let measurement = Test::Test.Benchmark.Measurement(durations: [.seconds(2), .seconds(4), .seconds(6)])
        return Test::Test.Diagnostic(
            name: .init(test: "sorts \"fast\"", suite: "Sorting", qualified: "App.Sorting.sorts"),
            metric: .median,
            measurement: measurement,
            environment: JSON.`JSON Tests`.environment,
            coefficientOfVariation: 50,
            medianAbsoluteDeviation: .seconds(2),
            outliers: 1,
            trend: .init(z: 2.5, interpretation: .increasing),
            threshold: .seconds(1),
            allocations: nil,
            comparison: .init(name: "sorts", current: measurement, baseline: .init(durations: [.seconds(3)])),
            historyAnalysis: .init(
                trend: .init(z: -1.25, interpretation: .decreasing),
                records: 7,
                latest: .seconds(4),
                earliest: .seconds(8),
                overallChange: -0.5
            )
        )
    }()

    static func lines(_ diagnostic: Test::Test.Diagnostic) -> [Swift.String] {
        ECMA.`48`.Control.stripping(diagnostic.formatted()).split(separator: "\n").map { Swift.String($0.drop { $0 == " " }) }
    }
}

extension `Test.Diagnostic Tests`.Test.Unit {
    @Test
    func `a complete diagnostic is written with every section`() {
        #expect(
            ECMA.`48`.Control.stripping(`Test.Diagnostic Tests`.Test.complete.formatted()) == """
                PERFORMANCE THRESHOLD EXCEEDED
                  Test:     App.Sorting.sorts
                  Metric:   median
                  Expected: < 1 s
                  Actual:   4 s
                  Factor:   4.00x threshold

                  Distribution:
                    Median: 4 s  Mean: 4 s  StdDev: 2 s
                    CV:     50.00% (NOISY - result may be unreliable)
                    Min:    2 s  Max: 6 s
                    p95:    6 s  p99: 6 s
                    MAD:    2 s   Outliers: 1 of 3

                  Trend:
                    Mann-Kendall Z: 2.50 (INCREASING - possible thermal throttle)

                  Baseline Comparison:
                    Baseline: 3 s
                    Current:  4 s
                    Change:   REGRESSION +33.33%

                  History (7 runs):
                    Cross-run Z:  -1.25 (IMPROVING over time)
                    Earliest:     8 s
                    Latest:       4 s
                    Overall:      -50.00%

                  Environment:
                    Architecture:  arm64
                    CPU Cores:     8 (physical) / 10 (logical)
                    Memory:        0 GB
                    Swift:         6.4
                    Optimization:  release
                    Feature Flags: NonisolatedNonsendingByDefault=true
                    OS:            Darwin 24.3.0
                """
        )
    }

    @Test
    func `a complete diagnostic is one JSON object between its marks`() throws {
        let json = `Test.Diagnostic Tests`.Test.complete.json()
        #expect(
            json == """
                <!-- PERFORMANCE_DIAGNOSTIC_BEGIN -->
                {
                  "test": "sorts \\"fast\\"",
                  "suite": "Sorting",
                  "qualified_name": "App.Sorting.sorts",
                  "status": "THRESHOLD_EXCEEDED",
                  "metric": "median",
                  "threshold": 1.0,
                  "actual": 4.0,
                  "factor": 4.00,
                  "distribution": {
                    "count": 3,
                    "min": 2.0,
                    "median": 4.0,
                    "mean": 4.0,
                    "max": 6.0,
                    "stddev": 2.0,
                    "cv": 50.00,
                    "mad": 2.0,
                    "p95": 6.0,
                    "p99": 6.0,
                    "outliers": 1
                  },
                  "trend": {
                    "mann_kendall_z": 2.50,
                    "interpretation": "increasing"
                  },
                  "environment": {
                    "arch": "arm64",
                    "physical_cores": 8,
                    "logical_cores": 10,
                    "memory_bytes": 1024,
                    "swift_version": "6.4",
                    "optimization": "release",
                    "feature_flags": {
                      "NonisolatedNonsendingByDefault": true,
                      "StrictMemorySafety": false
                    },
                    "os": "Darwin 24.3.0"
                  },
                  "baseline": {
                    "value": 3.0,
                    "change": 0.3333,
                    "is_regression": true
                  },
                  "history": {
                    "record_count": 7,
                    "mann_kendall_z": -1.25,
                    "interpretation": "decreasing",
                    "earliest_s": 8.0,
                    "latest_s": 4.0,
                    "overall_change": -0.5000
                  },
                  "durations_seconds": [2.000000, 4.000000, 6.000000]
                }
                <!-- PERFORMANCE_DIAGNOSTIC_END -->
                """
        )
        let object = json.split(separator: "\n").dropFirst().dropLast().joined(separator: "\n")
        #expect(try JSON.parse(object)["test"] == "sorts \"fast\"")
    }

    @Test
    func `a diagnostic with only what is required leaves the other lines out`() {
        #expect(
            ECMA.`48`.Control.stripping(`Test.Diagnostic Tests`.Test.diagnostic().formatted()) == """
                PERFORMANCE MEASUREMENT
                  Test:     Sorting.sorts
                  Metric:   median
                  Value:    4 s

                  Distribution:
                    Median: 4 s  Mean: 4 s  StdDev: 2 s
                    Min:    2 s  Max: 6 s
                    p95:    6 s  p99: 6 s

                  Trend:
                    Mann-Kendall Z: 0.00 (NO TREND - not thermal throttle)

                  Environment:
                    Architecture:  arm64
                    CPU Cores:     8 (physical) / 10 (logical)
                    Memory:        0 GB
                    Swift:         6.4
                    Optimization:  release
                    Feature Flags: NonisolatedNonsendingByDefault=true
                    OS:            Darwin 24.3.0
                """
        )
    }

    @Test
    func `the JSON with only what is required leaves the other members out`() {
        #expect(
            `Test.Diagnostic Tests`.Test.diagnostic().json() == """
                <!-- PERFORMANCE_DIAGNOSTIC_BEGIN -->
                {
                  "test": "sorts",
                  "qualified_name": "Sorting.sorts",
                  "status": "PASS",
                  "metric": "median",
                  "actual": 4.0,
                  "distribution": {
                    "count": 3,
                    "min": 2.0,
                    "median": 4.0,
                    "mean": 4.0,
                    "max": 6.0,
                    "stddev": 2.0,
                    "p95": 6.0,
                    "p99": 6.0,
                    "outliers": null
                  },
                  "trend": {
                    "mann_kendall_z": 0.00,
                    "interpretation": "none"
                  },
                  "environment": {
                    "arch": "arm64",
                    "physical_cores": 8,
                    "logical_cores": 10,
                    "memory_bytes": 1024,
                    "swift_version": "6.4",
                    "optimization": "release",
                    "feature_flags": {
                      "NonisolatedNonsendingByDefault": true,
                      "StrictMemorySafety": false
                    },
                    "os": "Darwin 24.3.0"
                  },
                  "durations_seconds": [2.000000, 4.000000, 6.000000]
                }
                <!-- PERFORMANCE_DIAGNOSTIC_END -->
                """
        )
    }

    @Test(arguments: [
        (5.0, "CV:     5.00% (STABLE - result is trustworthy)"),
        (5.5, "CV:     5.50% (MODERATE - consider more iterations)"),
        (10.0, "CV:     10.00% (MODERATE - consider more iterations)"),
        (10.5, "CV:     10.50% (NOISY - result may be unreliable)"),
    ])
    func `the variation says how far a result can be trusted`(variation: Double, line: Swift.String) {
        #expect(`Test.Diagnostic Tests`.Test.lines(`Test.Diagnostic Tests`.Test.diagnostic(variation: variation)).contains(line))
    }

    @Test
    func `a number of outliers that is not known is a question mark`() {
        #expect(
            `Test.Diagnostic Tests`.Test.lines(`Test.Diagnostic Tests`.Test.diagnostic(absoluteDeviation: .seconds(2)))
                .contains("MAD:    2 s   Outliers: ?")
        )
    }

    @Test
    func `a falling trend is a warmup effect in one run and a rising one a loss over many`() {
        let lines = `Test.Diagnostic Tests`.Test.lines(
            `Test.Diagnostic Tests`.Test.diagnostic(
                trend: .init(z: -2, interpretation: .decreasing),
                history: .init(
                    trend: .init(z: 2, interpretation: .increasing),
                    records: 3,
                    latest: .seconds(2),
                    earliest: .seconds(1),
                    overallChange: 1
                )
            )
        )
        #expect(lines.contains("Mann-Kendall Z: -2.00 (DECREASING - possible caching/warmup effect)"))
        #expect(lines.contains("Cross-run Z:  2.00 (DEGRADING over time)"))
    }

    @Test
    func `a history without a trend is stable`() {
        let history = Test::Test.History.Analysis(
            trend: .init(z: 0, interpretation: .none),
            records: 3,
            latest: .seconds(1),
            earliest: .seconds(1),
            overallChange: 0
        )
        #expect(
            `Test.Diagnostic Tests`.Test.lines(`Test.Diagnostic Tests`.Test.diagnostic(history: history))
                .contains("Cross-run Z:  0.00 (STABLE across runs)")
        )
    }

    @Test(arguments: [
        (2, "Change:   REGRESSION +100.00%"),
        (4, "Change:   NO CHANGE"),
        (8, "Change:   IMPROVEMENT -50.00%"),
    ])
    func `the comparison names its direction`(baseline: Int, line: Swift.String) {
        #expect(`Test.Diagnostic Tests`.Test.lines(`Test.Diagnostic Tests`.Test.diagnostic(baseline: [baseline])).contains(line))
    }

    @Test(arguments: [
        (true, true, "NonisolatedNonsendingByDefault=true, StrictMemorySafety=true"),
        (true, false, "NonisolatedNonsendingByDefault=true"),
        (false, true, "StrictMemorySafety=true"),
        (false, false, "none"),
    ])
    func `the environment names the features that are on`(nonsending: Bool, safety: Bool, flags: Swift.String) {
        var environment = JSON.`JSON Tests`.environment
        environment.features = .init(nonisolatedNonsendingByDefault: nonsending, strictMemorySafety: safety)
        #expect(
            `Test.Diagnostic Tests`.Test.lines(`Test.Diagnostic Tests`.Test.diagnostic(environment: environment))
                .contains("Feature Flags: \(flags)")
        )
    }

    @Test
    func `the summary lists the tests by name without the part they share`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            Test::Test.Diagnostic.summary([])
            Test::Test.Diagnostic.summary([
                `Test.Diagnostic Tests`.Test.diagnostic(name: .init(test: "a", qualified: "App.Summary.a"), seconds: [1]),
                `Test.Diagnostic Tests`.Test.diagnostic(name: .init(test: "b", qualified: "App.Suite.sorts")),
            ])
            Test::Test.Diagnostic.summary([`Test.Diagnostic Tests`.Test.diagnostic(name: .init(test: "a", qualified: "a"), seconds: [1])])
        }
        let output = ECMA.`48`.Control.stripping(Swift.String(printed: try #require(exit).standardOutputContent))
        #expect(
            output.hasSuffix(
                """

                PERFORMANCE SUMMARY

                | Test        |     Median |        Min |
                |-------------|------------|------------|
                | Suite.sorts |    4.000 s |    2.000 s |
                | Summary.a   |    1.000 s |    1.000 s |


                PERFORMANCE SUMMARY

                | Test |     Median |        Min |
                |------|------------|------------|
                | a    |    1.000 s |    1.000 s |


                """
            )
        )
        #expect(output.split(separator: "PERFORMANCE SUMMARY", omittingEmptySubsequences: false).count == 3)
    }

    @Test
    func `a collector gives each diagnostic once`() async {
        let collector = Test::Test.Diagnostic.Collector()
        await collector.append(`Test.Diagnostic Tests`.Test.complete)
        #expect(await collector.drain() == [`Test.Diagnostic Tests`.Test.complete])
        #expect(await collector.drain().isEmpty)
    }
}

extension `Test.Diagnostic Tests`.Test.`Edge Case` {
    @Test
    func `the factor is how many times the threshold the value is, and none within it`() {
        #expect(`Test.Diagnostic Tests`.Test.diagnostic(threshold: .seconds(1)).exceedanceFactor == 4)
        #expect(`Test.Diagnostic Tests`.Test.diagnostic(threshold: .seconds(4)).exceedanceFactor == nil)
        #expect(`Test.Diagnostic Tests`.Test.diagnostic().exceedanceFactor == nil)
    }

    @Test
    func `a threshold of zero gives JSON without a number for the factor`() {
        #expect(`Test.Diagnostic Tests`.Test.diagnostic(threshold: .zero).json().contains("\"factor\": null,"))
    }

    @Test
    func `a value wider than its column is written in full`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            Test::Test.Diagnostic.summary([`Test.Diagnostic Tests`.Test.diagnostic(seconds: [1_234_567_890])])
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)
        #expect(output.contains("| 1234567890.000 s | 1234567890.000 s |"))
    }
}

extension `Test.Diagnostic Tests`.Test.Unit {

    private static func makeDiagnostic(
        exceeded: Bool = true
    ) -> Test::Test.Diagnostic {
        let durations: [Swift.Duration] = (0..<10).map { .seconds(10 + $0) }
        let measurement = Test::Test.Benchmark.Measurement(durations: durations)
        let environment = Test::Test.Environment.capture()

        return Test::Test.Diagnostic(
            name: .init(test: "example test", qualified: "TestModule.ExampleSuite.example test"),
            metric: .median,
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: measurement.coefficientOfVariation,
            medianAbsoluteDeviation: measurement.deviation.medianAbsolute,
            outliers: measurement.outliers(),
            trend: Test::Test.Benchmark.Trend(mannKendall: durations),
            threshold: exceeded ? .seconds(5) : nil,
            allocations: nil
        )
    }

    @Test
    func `formatted Contains Test Name`() {
        let diag = Self.makeDiagnostic()
        #expect(diag.formatted().contains("example test"))
    }

    @Test
    func `formatted Contains CV`() {
        let diag = Self.makeDiagnostic()
        #expect(diag.formatted().contains("CV:"))
    }

    @Test
    func `formatted Contains Environment`() {
        let diag = Self.makeDiagnostic()
        let output = diag.formatted()
        #expect(output.contains("Architecture:"))
        #expect(output.contains("CPU Cores:"))
        #expect(output.contains("Optimization:"))
    }

    @Test
    func `formatted Contains Trend`() {
        let diag = Self.makeDiagnostic()
        #expect(diag.formatted().contains("Mann-Kendall Z:"))
    }

    @Test
    func `formatted Contains Factor`() {
        let diag = Self.makeDiagnostic(exceeded: true)
        #expect(diag.formatted().contains("Factor:"))
    }

    @Test
    func `json Block Has Delimiters`() {
        let diag = Self.makeDiagnostic()
        let json = diag.json()
        #expect(json.contains("<!-- PERFORMANCE_DIAGNOSTIC_BEGIN -->"))
        #expect(json.contains("<!-- PERFORMANCE_DIAGNOSTIC_END -->"))
    }

    @Test
    func `json Block Contains Environment`() {
        let diag = Self.makeDiagnostic()
        let json = diag.json()
        #expect(json.contains("\"arch\":"))
        #expect(json.contains("\"feature_flags\":"))
    }

    @Test
    func `no Threshold Shows Pass`() {
        let diag = Self.makeDiagnostic(exceeded: false)
        #expect(diag.formatted().contains("PERFORMANCE MEASUREMENT"))
        #expect(!diag.formatted().contains("Factor:"))
    }
}
