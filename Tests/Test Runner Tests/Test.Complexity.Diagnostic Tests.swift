import Console
import JSON
import Test_Runner_Test_Support
import Testing

private typealias SUT = Test::Test

enum `Test.Complexity.Diagnostic Tests` {}

extension `Test.Complexity.Diagnostic Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
    }
}

extension `Test.Complexity.Diagnostic Tests`.Test {
    static let defaultSizes = [
        100, 300, 1_000, 3_000, 10_000,
        30_000, 100_000, 300_000, 1_000_000, 3_000_000,
    ]

    fileprivate static func linearDiagnostic() -> Test::Test.Complexity.Diagnostic {
        let points: [(size: Int, metric: Swift.Duration)] = defaultSizes.map { n in
            (size: n, metric: Swift.Duration.seconds(1e-8 * Double(n)))
        }
        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant, .logarithmic, .linear, .linearithmic, .quadratic, .cubic]
        )
        let result = Test::Test.Complexity.classify(evidence)

        return Test::Test.Complexity.Diagnostic(
            result: result,
            points: points,
            metric: .median,
            policy: .default
        )
    }

    fileprivate static func inconclusiveDiagnostic() -> Test::Test.Complexity.Diagnostic {
        let points: [(size: Int, metric: Swift.Duration)] = [
            (size: 100, metric: .milliseconds(1)),
            (size: 200, metric: .milliseconds(1)),
        ]
        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant, .logarithmic, .linear, .quadratic]
        )
        let result = Test::Test.Complexity.classify(evidence)

        return Test::Test.Complexity.Diagnostic(
            result: result,
            points: points,
            metric: .median,
            policy: .default
        )
    }
}

extension `Test.Complexity.Diagnostic Tests`.Test.Unit {

    @Test
    func `linear diagnostic contains expected sections`() {
        let diagnostic = `Test.Complexity.Diagnostic Tests`.Test.linearDiagnostic()
        let output = diagnostic.formatted()

        #expect(output.contains("COMPLEXITY ANALYSIS"))
        #expect(output.contains("Continuous Exponent"))
        #expect(output.contains("Best Candidate"))
        #expect(output.contains("Confidence"))
        #expect(output.contains("Measurements"))
        #expect(output.contains("Top Candidates"))
    }

    @Test
    func `inconclusive diagnostic shows inconclusive header`() {
        let diagnostic = `Test.Complexity.Diagnostic Tests`.Test.inconclusiveDiagnostic()
        let output = diagnostic.formatted()

        #expect(output.contains("INCONCLUSIVE"))
        #expect(output.contains("Continuous Exponent"))
        #expect(output.contains("Measurements"))
    }

    @Test
    func `baseline comparison appears in formatted output`() {
        var diagnostic = `Test.Complexity.Diagnostic Tests`.Test.linearDiagnostic()
        diagnostic.baselineComparison = Test::Test.Complexity.Baseline.Comparison(
            previous: Test::Test.Complexity.Baseline(
                complexity: .quadratic,
                exponent: 2.0,
                confidence: .high,
                rSquared: 0.99
            ),
            current: Test::Test.Complexity.Baseline(
                complexity: .linear,
                exponent: 1.0,
                confidence: .high,
                rSquared: 0.99
            )
        )
        let output = diagnostic.formatted()

        #expect(output.contains("Baseline Comparison"))
        #expect(output.contains("Previous"))
        #expect(output.contains("Current"))
        #expect(output.contains("IMPROVED"))
    }

    @Test
    func `regression baseline shows regression label`() {
        var diagnostic = `Test.Complexity.Diagnostic Tests`.Test.linearDiagnostic()
        diagnostic.baselineComparison = Test::Test.Complexity.Baseline.Comparison(
            previous: Test::Test.Complexity.Baseline(
                complexity: .linear,
                exponent: 1.0,
                confidence: .high,
                rSquared: 0.99
            ),
            current: Test::Test.Complexity.Baseline(
                complexity: .quadratic,
                exponent: 2.0,
                confidence: .high,
                rSquared: 0.99
            )
        )
        let output = diagnostic.formatted()

        #expect(output.contains("REGRESSION"))
    }

    @Test
    func `reasons section appears when reasons exist`() {
        let diagnostic = `Test.Complexity.Diagnostic Tests`.Test.inconclusiveDiagnostic()
        let output = diagnostic.formatted()

        #expect(output.contains("Reasons"))
    }
}

extension `Test.Complexity.Diagnostic Tests`.Test.Unit {

    @Test
    func `JSON block contains delimiters`() {
        let diagnostic = `Test.Complexity.Diagnostic Tests`.Test.linearDiagnostic()
        let json = diagnostic.json()

        #expect(json.contains("<!-- COMPLEXITY_DIAGNOSTIC_BEGIN -->"))
        #expect(json.contains("<!-- COMPLEXITY_DIAGNOSTIC_END -->"))
    }

    @Test
    func `JSON block contains required fields`() {
        let diagnostic = `Test.Complexity.Diagnostic Tests`.Test.linearDiagnostic()
        let json = diagnostic.json()

        #expect(json.contains("\"exponent\""))
        #expect(json.contains("\"best\""))
        #expect(json.contains("\"confidence\""))
        #expect(json.contains("\"candidates\""))
        #expect(json.contains("\"points\""))
        #expect(json.contains("\"growth_ratios\""))
    }

    @Test
    func `JSON block includes baseline when present`() {
        var diagnostic = `Test.Complexity.Diagnostic Tests`.Test.linearDiagnostic()
        diagnostic.baselineComparison = Test::Test.Complexity.Baseline.Comparison(
            previous: Test::Test.Complexity.Baseline(
                complexity: .linear,
                exponent: 1.0,
                confidence: .high,
                rSquared: 0.99
            ),
            current: Test::Test.Complexity.Baseline(
                complexity: .quadratic,
                exponent: 2.0,
                confidence: .high,
                rSquared: 0.99
            )
        )
        let json = diagnostic.json()

        #expect(json.contains("\"baseline\""))
        #expect(json.contains("\"previous_class\""))
        #expect(json.contains("\"class_regressed\": true"))
    }

    @Test
    func `JSON block has null baseline when absent`() {
        let diagnostic = `Test.Complexity.Diagnostic Tests`.Test.linearDiagnostic()
        let json = diagnostic.json()

        #expect(json.contains("\"baseline\": null"))
    }
}

extension `Test.Complexity.Diagnostic Tests`.Test {
    private static func fit(_ rSquared: Double) -> Sample.Regression.Fit {
        .init(slope: 1, intercept: 0, rSquared: rSquared, meanSquaredError: 0)
    }

    fileprivate static let candidates: [SUT.Benchmark.Complexity.Candidate.Fit] = [
        (.linear, 0.99), (.linearithmic, 0.985), (.quadratic, 0.9), (.cubic, 0.8),
    ].map { .init(complexity: $0, regression: fit($1), effectiveExponent: 1) }

    fileprivate static func baseline(_ complexity: SUT.Benchmark.Complexity.Class?, _ exponent: Double) -> SUT.Complexity.Baseline {
        .init(complexity: complexity, exponent: exponent, confidence: .high, rSquared: nil)
    }

    fileprivate static func diagnostic(
        best: SUT.Benchmark.Complexity.Candidate.Fit?,
        confidence: SUT.Complexity.Confidence,
        ambiguousWith: [SUT.Benchmark.Complexity.Class] = [],
        reasons: [SUT.Complexity.Reason] = [],
        candidates: [SUT.Benchmark.Complexity.Candidate.Fit] = [],
        growthRatios: [Double] = [],
        points: [(size: Int, metric: Swift.Duration)] = [],
        comparison: SUT.Complexity.Baseline.Comparison? = nil
    ) -> SUT.Complexity.Diagnostic {
        .init(
            result: .init(
                evidence: .init(
                    exponent: .init(value: 1.0625, coefficient: 1, fit: fit(0.96875)),
                    candidates: candidates,
                    growthRatios: growthRatios,
                    monotonicity: .init(z: 0, interpretation: .none),
                    points: points,
                    metricCV: 0
                ),
                best: best,
                confidence: confidence,
                ambiguousWith: ambiguousWith,
                reasons: reasons
            ),
            points: points,
            metric: .median,
            policy: .default,
            baselineComparison: comparison
        )
    }

    fileprivate static let complete = diagnostic(
        best: candidates[0],
        confidence: .medium,
        ambiguousWith: [.linearithmic, .quadratic],
        reasons: [.inconsistentSignals, .nonMonotone],
        candidates: candidates,
        growthRatios: [2, 2.5],
        points: [(size: 10, metric: .seconds(1)), (size: 20, metric: .seconds(2)), (size: 40, metric: .seconds(5))],
        comparison: .init(previous: baseline(.linear, 1), current: baseline(.quadratic, 2))
    )

    fileprivate static let empty = diagnostic(best: nil, confidence: .inconclusive)
}

extension `Test.Complexity.Diagnostic Tests`.Test.Unit {
    @Test
    func `a complete diagnostic is written with every section`() {
        #expect(
            ECMA.`48`.Control.stripping(`Test.Complexity.Diagnostic Tests`.Test.complete.formatted()) == """
                COMPLEXITY ANALYSIS — LINEAR

                  Continuous Exponent:
                    k = 1.063  (T ≈ c·nᵏ)
                    R² = 0.9688

                  Best Candidate:
                    linear  R² = 0.9900
                    Confidence: MEDIUM
                    Ambiguous with: linearithmic, quadratic

                  Reasons:
                    • inconsistentSignals
                    • nonMonotone

                  Measurements:
                    n=10  →  1 s
                    n=20  →  2 s
                    n=40  →  5 s

                  Growth Ratios:
                    [2.00, 2.50]

                  Top Candidates:
                    linear  R² = 0.9900
                    linearithmic  R² = 0.9850
                    quadratic  R² = 0.9000

                  Baseline Comparison:
                    Previous: linear (k=1.000)
                    Current:  quadratic (k=2.000)
                    REGRESSION — class worsened from linear to quadratic
                """
        )
    }

    @Test
    func `a complete diagnostic is one JSON object between its marks`() throws {
        let json = `Test.Complexity.Diagnostic Tests`.Test.complete.json()
        #expect(
            json == """
                <!-- COMPLEXITY_DIAGNOSTIC_BEGIN -->
                {
                  "exponent": {
                    "k": 1.0625,
                    "r_squared": 0.9688
                  },
                  "best": {
                    "class": "linear",
                    "r_squared": 0.9900
                  },
                  "confidence": "medium",
                  "ambiguous_with": ["linearithmic", "quadratic"],
                  "reasons": ["inconsistentSignals", "nonMonotone"],
                  "candidates": [
                    {"class": "linear", "r_squared": 0.9900},
                    {"class": "linearithmic", "r_squared": 0.9850},
                    {"class": "quadratic", "r_squared": 0.9000},
                    {"class": "cubic", "r_squared": 0.8000}
                  ],
                  "points": [
                    {"size": 10, "seconds": 1.000000},
                    {"size": 20, "seconds": 2.000000},
                    {"size": 40, "seconds": 5.000000}
                  ],
                  "growth_ratios": [2.000, 2.500],
                  "baseline": {
                    "previous_class": "linear",
                    "previous_exponent": 1.0000,
                    "exponent_drift": 1.0000,
                    "class_regressed": true,
                    "is_regression": true
                  }
                }
                <!-- COMPLEXITY_DIAGNOSTIC_END -->
                """
        )
        let object = json.split(separator: "\n").dropFirst().dropLast().joined(separator: "\n")
        #expect(try JSON.parse(object)["confidence"] == "medium")
    }

    @Test
    func `a diagnostic of no measurement leaves the other sections out`() {
        #expect(
            ECMA.`48`.Control.stripping(`Test.Complexity.Diagnostic Tests`.Test.empty.formatted()) == """
                COMPLEXITY ANALYSIS — INCONCLUSIVE

                  Continuous Exponent:
                    k = 1.063  (T ≈ c·nᵏ)
                    R² = 0.9688

                  Measurements:
                """
        )
    }

    @Test
    func `the JSON of no measurement holds nulls and empty arrays`() {
        #expect(
            `Test.Complexity.Diagnostic Tests`.Test.empty.json() == """
                <!-- COMPLEXITY_DIAGNOSTIC_BEGIN -->
                {
                  "exponent": {
                    "k": 1.0625,
                    "r_squared": 0.9688
                  },
                  "best": null,
                  "confidence": "inconclusive",
                  "ambiguous_with": [],
                  "reasons": [],
                  "candidates": [
                  ],
                  "points": [
                  ],
                  "growth_ratios": [],
                  "baseline": null
                }
                <!-- COMPLEXITY_DIAGNOSTIC_END -->
                """
        )
    }

    @Test(arguments: [
        (SUT.Complexity.Confidence.high, "COMPLEXITY ANALYSIS — LINEAR", "HIGH"),
        (.medium, "COMPLEXITY ANALYSIS — LINEAR", "MEDIUM"),
        (.low, "COMPLEXITY ANALYSIS — LINEAR", "LOW"),
        (.inconclusive, "COMPLEXITY ANALYSIS — INCONCLUSIVE", "INCONCLUSIVE"),
    ])
    fileprivate func `the heading and the best candidate state the confidence`(
        confidence: SUT.Complexity.Confidence,
        heading: Swift.String,
        label: Swift.String
    ) {
        let diagnostic = `Test.Complexity.Diagnostic Tests`.Test.diagnostic(
            best: `Test.Complexity.Diagnostic Tests`.Test.candidates[0],
            confidence: confidence
        )
        let lines = ECMA.`48`.Control.stripping(diagnostic.formatted()).split(separator: "\n")
        #expect(lines.first == heading[...])
        #expect(lines.contains("    Confidence: \(label)"))
    }

    @Test
    func `a sure result without a class says that there is none`() {
        let text = `Test.Complexity.Diagnostic Tests`.Test.diagnostic(best: nil, confidence: .low).formatted()
        #expect(ECMA.`48`.Control.stripping(text).hasPrefix("COMPLEXITY ANALYSIS — NO RESULT\n"))
    }

    @Test(arguments: [
        (SUT.Benchmark.Complexity.Class?.some(.linear), 1.0, "REGRESSION — class worsened from linear to quadratic"),
        (.some(.cubic), 3.0, "IMPROVED — class improved from cubic to quadratic"),
        (.some(.quadratic), 1.5, "DRIFT — exponent shifted by 0.500"),
        (.some(.quadratic), 2.0, "NO CHANGE"),
        (nil, 2.0, "NO CHANGE"),
    ])
    fileprivate func `the comparison with the baseline ends in one verdict`(
        previous: SUT.Benchmark.Complexity.Class?,
        exponent: Double,
        verdict: Swift.String
    ) {
        let suite = `Test.Complexity.Diagnostic Tests`.Test.self
        let diagnostic = suite.diagnostic(
            best: nil,
            confidence: .low,
            comparison: .init(previous: suite.baseline(previous, exponent), current: suite.baseline(.quadratic, 2))
        )
        let lines = ECMA.`48`.Control.stripping(diagnostic.formatted()).split(separator: "\n")
        #expect(lines.last == "    \(verdict)"[...])
        #expect(lines.contains { $0.hasPrefix("    Previous: \(previous?.description ?? "inconclusive") (k=") })
    }

    @Test
    func `the JSON of a baseline without a class holds null for it`() {
        let suite = `Test.Complexity.Diagnostic Tests`.Test.self
        let diagnostic = suite.diagnostic(
            best: nil,
            confidence: .low,
            comparison: .init(previous: suite.baseline(nil, .nan), current: suite.baseline(nil, 1))
        )
        #expect(diagnostic.json().contains("\"previous_class\": null,"))
        #expect(diagnostic.json().contains("\"previous_exponent\": null,"))
        #expect(ECMA.`48`.Control.stripping(diagnostic.formatted()).contains("Current:  inconclusive (k=1.000)"))
    }
}
