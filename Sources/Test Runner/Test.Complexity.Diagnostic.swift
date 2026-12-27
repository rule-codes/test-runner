import Console
import Product_Macro
import Test

extension Test.Complexity {
    @Memberwise
    @frozen public struct Diagnostic {
        public let result: Test.Complexity.Result

        public let points: [(size: Int, metric: Swift.Duration)]

        public let metric: Sample.Metric

        public let policy: Policy

        public var baselineComparison: Baseline.Comparison?
    }
}

extension Test.Complexity.Diagnostic {
    public func formatted() -> Swift.String {
        let evidence = result.evidence
        var text = _heading
        text.reserveCapacity(1_024)
        text += """


              Continuous Exponent:
                k = \(Test.Rendering.number(evidence.exponent.value, digits: 3))  (T ≈ c·nᵏ)
                R² = \(Test.Rendering.number(evidence.exponent.fit.rSquared, digits: 4))
            """

        if let best = result.best {
            text += """


                  Best Candidate:
                """
            text += Self._line(best)
            text += "\n    Confidence: \(_confidence)"
            if !result.ambiguousWith.isEmpty {
                text += "\n    Ambiguous with: \(result.ambiguousWith.map(\.description).joined(separator: ", "))"
            }
        }

        if !result.reasons.isEmpty {
            text += "\n\n  Reasons:"
            for reason in result.reasons { text += "\n    • \(reason)" }
        }

        text += "\n\n  Measurements:"
        for point in points {
            text += "\n    n="
            text += point.size.description
            text += "  →  "
            text += Test.Rendering.duration(point.metric)
        }

        if !evidence.growthRatios.isEmpty {
            text += """


                  Growth Ratios:
                    [\(evidence.growthRatios.map { Test.Rendering.number($0, digits: 2) }.joined(separator: ", "))]
                """
        }

        if !evidence.candidates.isEmpty {
            text += "\n\n  Top Candidates:"
            for candidate in evidence.candidates.prefix(3) { text += Self._line(candidate) }
        }

        if let baselineComparison { text += Self._section(baselineComparison) }
        return text
    }

    private var _heading: Swift.String {
        guard result.confidence != .inconclusive else {
            return Test.Rendering.styled("COMPLEXITY ANALYSIS — INCONCLUSIVE", .warning)
        }
        guard let best = result.best else {
            return Test.Rendering.styled("COMPLEXITY ANALYSIS — NO RESULT", .warning)
        }
        return Test.Rendering.styled("COMPLEXITY ANALYSIS — \(best.complexity.description.uppercased())", .success)
    }

    private var _confidence: Swift.String {
        switch result.confidence {
        case .high: Test.Rendering.styled("HIGH", .success)
        case .medium: Test.Rendering.styled("MEDIUM", .warning)
        case .low: Test.Rendering.styled("LOW", .warning)
        case .inconclusive: Test.Rendering.styled("INCONCLUSIVE", .error)
        }
    }

    private static func _line(_ candidate: Test.Benchmark.Complexity.Candidate.Fit) -> Swift.String {
        "\n    \(candidate.complexity.description)  R² = \(Test.Rendering.number(candidate.regression.rSquared, digits: 4))"
    }

    private static func _section(_ comparison: Test.Complexity.Baseline.Comparison) -> Swift.String {
        let previous = comparison.previous.complexity?.description ?? "inconclusive"
        let current = comparison.current.complexity?.description ?? "inconclusive"
        let verdict =
            if comparison.regressed {
                Test.Rendering.styled("REGRESSION — class worsened from \(previous) to \(current)", .error)
            } else if comparison.improved {
                Test.Rendering.styled("IMPROVED — class improved from \(previous) to \(current)", .success)
            } else if comparison.drift(exceeds: 0.3) {
                Test.Rendering.styled("DRIFT — exponent shifted by \(Test.Rendering.number(comparison.drift, digits: 3))", .warning)
            } else {
                "NO CHANGE"
            }
        return """


              Baseline Comparison:
                Previous: \(previous) (k=\(Test.Rendering.number(comparison.previous.exponent, digits: 3)))
                Current:  \(current) (k=\(Test.Rendering.number(comparison.current.exponent, digits: 3)))
                \(verdict)
            """
    }
}

extension Test.Complexity.Diagnostic {
    public func json() -> Swift.String {
        let evidence = result.evidence
        var json = ""
        json.reserveCapacity(2_048)
        json += """
            <!-- COMPLEXITY_DIAGNOSTIC_BEGIN -->
            {
              "exponent": {
                "k": \(Test.Rendering.json(evidence.exponent.value, digits: 4)),
                "r_squared": \(Test.Rendering.json(evidence.exponent.fit.rSquared, digits: 4))
              },
              "best": \(_best),
              "confidence": "\(result.confidence)",
              "ambiguous_with": [\(result.ambiguousWith.map { "\"\($0)\"" }.joined(separator: ", "))],
              "reasons": [\(result.reasons.map { "\"\($0)\"" }.joined(separator: ", "))],
              "candidates": [
            """
        for (index, candidate) in evidence.candidates.enumerated() {
            json += index == 0 ? "\n" : ",\n"
            json += "    {\"class\": \"\(candidate.complexity)\", \"r_squared\": \(Test.Rendering.json(candidate.regression.rSquared, digits: 4))}"
        }
        json += "\n  ],\n  \"points\": ["
        for (index, point) in points.enumerated() {
            json += index == 0 ? "\n" : ",\n"
            json += "    {\"size\": \(point.size), \"seconds\": \(Test.Rendering.json(point.metric.in.seconds, digits: 6))}"
        }
        json += """

              ],
              "growth_ratios": [\(evidence.growthRatios.map { Test.Rendering.json($0, digits: 3) }.joined(separator: ", "))],
              "baseline": \(_baseline)
            }
            <!-- COMPLEXITY_DIAGNOSTIC_END -->
            """
        return json
    }

    private var _best: Swift.String {
        guard let best = result.best else { return "null" }
        return """
            {
                "class": "\(best.complexity)",
                "r_squared": \(Test.Rendering.json(best.regression.rSquared, digits: 4))
              }
            """
    }

    private var _baseline: Swift.String {
        guard let comparison = baselineComparison else { return "null" }
        return """
            {
                "previous_class": \(comparison.previous.complexity.map { "\"\($0)\"" } ?? "null"),
                "previous_exponent": \(Test.Rendering.json(comparison.previous.exponent, digits: 4)),
                "exponent_drift": \(Test.Rendering.json(comparison.drift, digits: 4)),
                "class_regressed": \(comparison.regressed),
                "is_regression": \(comparison.isRegression)
              }
            """
    }
}
