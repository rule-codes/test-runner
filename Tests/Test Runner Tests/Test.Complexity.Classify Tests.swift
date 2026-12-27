import Numeric
import Test_Runner_Test_Support
import Testing

private typealias SUT = Test::Test

extension `Test.Complexity Tests` {
    @Suite
    struct Classify {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Test.Complexity Tests`.Classify {
    static let defaultSizes = [
        100, 300, 1_000, 3_000, 10_000,
        30_000, 100_000, 300_000, 1_000_000, 3_000_000,
    ]

    fileprivate static let classes: [SUT.Benchmark.Complexity.Class] = [
        .constant, .logarithmic, .linear, .linearithmic, .quadratic, .cubic,
    ]

    fileprivate static func evidence(
        _ transform: (Double) -> Double
    ) -> SUT.Benchmark.Complexity.Evidence {
        let points: [(size: Int, metric: Swift.Duration)] = defaultSizes.map { n in
            let seconds = transform(Double(n))
            return (size: n, metric: Swift.Duration.seconds(seconds))
        }
        return SUT.Benchmark.Complexity.evidence(from: points, classes: classes)
    }
}

extension `Test.Complexity Tests`.Classify.Unit {

    @Test
    func `quadratic data classified correctly`() {
        let evidence = `Test.Complexity Tests`.Classify.evidence { n in 1e-12 * n * n }
        let result = Test::Test.Complexity.classify(evidence)

        #expect(result.best?.complexity == .quadratic)
        #expect(result.confidence != .inconclusive)
    }

    @Test
    func `cubic data classified correctly`() {
        let evidence = `Test.Complexity Tests`.Classify.evidence { n in 1e-17 * n * n * n }
        let result = Test::Test.Complexity.classify(evidence)

        #expect(result.best?.complexity == .cubic)
        #expect(result.confidence != .inconclusive)
    }

    @Test
    func `linear data classified correctly`() {
        let evidence = `Test.Complexity Tests`.Classify.evidence { n in 1e-8 * n }
        let result = Test::Test.Complexity.classify(evidence)

        #expect(result.best?.complexity == .linear)
        #expect(result.confidence != .inconclusive)
    }

    @Test
    func `relaxed separation thresholds elevate confidence`() {
        let evidence = `Test.Complexity Tests`.Classify.evidence { n in 1e-8 * n }

        let defaultResult = Test::Test.Complexity.classify(evidence)

        var relaxed = Test::Test.Complexity.Policy.default
        relaxed.separation.high = 0.0001
        relaxed.separation.medium = 0.00001

        let relaxedResult = Test::Test.Complexity.classify(evidence, under: relaxed)

        #expect(relaxedResult.confidence == .high || relaxedResult.confidence == .medium)
        #expect(defaultResult.best?.complexity == relaxedResult.best?.complexity)
    }
}

extension `Test.Complexity Tests`.Classify.`Edge Case` {

    @Test
    func `weak continuous fit triggers weakContinuousFit reason`() {
        let sizes = `Test.Complexity Tests`.Classify.defaultSizes
        let points: [(size: Int, metric: Swift.Duration)] = sizes.enumerated().map { i, n in
            let seconds = i % 2 == 0 ? 0.001 : 1e-8 * Double(n)
            return (size: n, metric: Swift.Duration.seconds(seconds))
        }
        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: `Test.Complexity Tests`.Classify.classes
        )

        var policy = Test::Test.Complexity.Policy.default
        policy.floor.logLog = 0.99
        policy.variation = 0

        let result = Test::Test.Complexity.classify(evidence, under: policy)

        #expect(result.confidence == .inconclusive)
        #expect(result.reasons.contains(.weakContinuousFit))
    }

    @Test
    func `no viable candidates triggers noSeparatedWinner`() {
        let sizes = `Test.Complexity Tests`.Classify.defaultSizes
        let points: [(size: Int, metric: Swift.Duration)] = sizes.enumerated().map { i, n in
            let base = 1e-8 * Double(n)
            let seconds = i % 2 == 0 ? base * 3.0 : base
            return (size: n, metric: Swift.Duration.seconds(seconds))
        }
        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: `Test.Complexity Tests`.Classify.classes
        )

        var policy = Test::Test.Complexity.Policy.default
        policy.floor.candidate = 0.9999
        policy.variation = 0

        let result = Test::Test.Complexity.classify(evidence, under: policy)

        #expect(result.confidence == .inconclusive)
    }

    @Test
    func `multiple gates can fire simultaneously`() {
        let points: [(size: Int, metric: Swift.Duration)] = [
            (size: 100, metric: .milliseconds(1)),
            (size: 110, metric: .milliseconds(2)),
        ]
        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: `Test.Complexity Tests`.Classify.classes
        )

        var policy = Test::Test.Complexity.Policy.default
        policy.variation = 0

        let result = Test::Test.Complexity.classify(evidence, under: policy)

        #expect(result.confidence == .inconclusive)
        #expect(result.reasons.contains(.insufficientData))
        #expect(result.reasons.contains(.insufficientScaleRange))
    }
}

extension `Test.Complexity Tests`.Classify.Unit {

    @Test
    func `relaxed thresholds produce higher confidence`() {
        let evidence = `Test.Complexity Tests`.Classify.evidence { n in 1e-8 * n }

        var relaxed = Test::Test.Complexity.Policy.default
        relaxed.separation.high = 0.0001
        relaxed.separation.medium = 0.00001

        let result = Test::Test.Complexity.classify(evidence, under: relaxed)

        #expect(result.best?.complexity == .linear)
        #expect(result.confidence == .high || result.confidence == .medium)
    }

    @Test
    func `strict thresholds produce lower confidence`() {
        let evidence = `Test.Complexity Tests`.Classify.evidence { n in 1e-12 * n * n }

        var strict = Test::Test.Complexity.Policy.default
        strict.separation.high = 0.5
        strict.separation.medium = 0.3

        let result = Test::Test.Complexity.classify(evidence, under: strict)

        #expect(result.best?.complexity == .quadratic)
        #expect(result.confidence != .inconclusive)
    }

    @Test
    func `reduced candidate set at evidence level changes classification`() {
        let sizes = `Test.Complexity Tests`.Classify.defaultSizes
        let points: [(size: Int, metric: Swift.Duration)] = sizes.map { n in
            (size: n, metric: Swift.Duration.seconds(1e-8 * Double(n)))
        }
        let evidence = SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant, .cubic]
        )
        let result = Test::Test.Complexity.classify(evidence)

        #expect(result.best?.complexity != .linear)
    }

    @Test
    func `high candidate floor filters marginal fits`() {
        let evidence = `Test.Complexity Tests`.Classify.evidence { n in 1e-8 * n }

        var policy = Test::Test.Complexity.Policy.default
        policy.floor.candidate = 0.999

        let result = Test::Test.Complexity.classify(evidence, under: policy)

        #expect(result.best?.complexity == .linear)
        #expect(result.confidence != Test::Test.Complexity.Confidence.inconclusive)
    }
}

extension `Test.Complexity Tests`.Classify {
    fileprivate static func candidate(
        _ complexity: SUT.Benchmark.Complexity.Class,
        rSquared: Double,
        slope: Double = 1,
        exponent: Double = 0
    ) -> SUT.Benchmark.Complexity.Candidate.Fit {
        .init(
            complexity: complexity,
            regression: .init(slope: slope, intercept: 0, rSquared: rSquared, meanSquaredError: 0),
            effectiveExponent: exponent
        )
    }

    fileprivate static func evidence(
        trend: SUT.Benchmark.Trend.Interpretation = .increasing,
        variation: Double = 1,
        sizes: [Int] = [1, 2, 4],
        exponent: Double = 0,
        fit: Double = 1,
        candidates: [SUT.Benchmark.Complexity.Candidate.Fit] = []
    ) -> SUT.Benchmark.Complexity.Evidence {
        .init(
            exponent: .init(
                value: exponent,
                coefficient: 1,
                fit: .init(slope: 1, intercept: 0, rSquared: fit, meanSquaredError: 0)
            ),
            candidates: candidates,
            growthRatios: [],
            monotonicity: .init(z: 0, interpretation: trend),
            points: sizes.map { (size: $0, metric: .seconds(1)) },
            metricCV: variation
        )
    }

    fileprivate static let policy = SUT.Complexity.Policy(
        candidates: classes,
        minimum: (points: 3, scale: 4),
        floor: (logLog: 0.5, candidate: 0.5),
        separation: (high: 0.25, medium: 0.125),
        exponentConsistencyTolerance: 0.25,
        variation: 1
    )
}

extension `Test.Complexity Tests`.Classify.`Edge Case` {

    @Test(arguments: [
        (0.0, SUT.Complexity.Confidence.high),
        (0.2, .medium),
        (0.5, .low),
    ])
    fileprivate func `flat measurements are constant, surer the less they vary`(variation: Double, confidence: SUT.Complexity.Confidence) {
        let suite = `Test.Complexity Tests`.Classify.self
        let result = SUT.Complexity.classify(suite.evidence(trend: .none, variation: variation), under: suite.policy)

        #expect(result.best?.complexity == .constant)
        #expect(result.best?.regression.rSquared == 0)
        #expect(result.confidence == confidence)
        #expect(result.reasons.isEmpty)
    }

    @Test
    func `a constant result carries the fit that was measured for it`() {
        let suite = `Test.Complexity Tests`.Classify.self
        let fits = [suite.candidate(.linear, rSquared: 0.9), suite.candidate(.constant, rSquared: 0.75)]
        let result = SUT.Complexity.classify(suite.evidence(trend: .none, variation: 0, candidates: fits), under: suite.policy)

        #expect(result.best == fits[1])
    }

    @Test
    func `each gate that evidence does not pass is a reason`() {
        let suite = `Test.Complexity Tests`.Classify.self
        func reasons(_ evidence: SUT.Benchmark.Complexity.Evidence) -> [SUT.Complexity.Reason] {
            let result = SUT.Complexity.classify(evidence, under: suite.policy)
            #expect(result.best == nil && result.confidence == .inconclusive)
            return result.reasons
        }

        #expect(reasons(suite.evidence(trend: .none, variation: 1)) == [.nonMonotone])
        #expect(reasons(suite.evidence(trend: .decreasing, variation: 0)) == [.nonMonotone])
        #expect(reasons(suite.evidence(sizes: [1, 4])) == [.insufficientData])
        #expect(reasons(suite.evidence(sizes: [1, 2, 3])) == [.insufficientScaleRange])
        #expect(reasons(suite.evidence(sizes: [0, 2, 4])) == [.insufficientScaleRange])
        #expect(reasons(suite.evidence(sizes: [])) == [.insufficientData, .insufficientScaleRange])
        #expect(reasons(suite.evidence(fit: 0.25)) == [.weakContinuousFit])
        #expect(reasons(suite.evidence(fit: 0.5)) == [.noSeparatedWinner])
    }

    @Test
    func `a candidate counts from the floor up and only when it grows`() {
        let suite = `Test.Complexity Tests`.Classify.self
        let flat = suite.candidate(.linear, rSquared: 1, slope: 0)
        let weak = suite.candidate(.cubic, rSquared: 0.25)
        let enough = suite.candidate(.quadratic, rSquared: 0.5)

        #expect(SUT.Complexity.classify(suite.evidence(candidates: [flat, enough, weak]), under: suite.policy).best == enough)
        #expect(SUT.Complexity.classify(suite.evidence(candidates: [flat, weak]), under: suite.policy).best == nil)
    }

    @Test(arguments: [
        (0.75, SUT.Complexity.Confidence.high, SUT.Complexity.Confidence.medium, false),
        (0.875, .medium, .low, false),
        (0.9375, .low, .low, true),
    ])
    fileprivate func `the lead of the best candidate gives the confidence, one less when the exponent disagrees`(
        runnerUp: Double,
        confidence: SUT.Complexity.Confidence,
        doubted: SUT.Complexity.Confidence,
        isAmbiguous: Bool
    ) {
        let suite = `Test.Complexity Tests`.Classify.self
        let fits = [suite.candidate(.linear, rSquared: 1), suite.candidate(.quadratic, rSquared: runnerUp)]
        let agreed = SUT.Complexity.classify(suite.evidence(exponent: 0.25, candidates: fits), under: suite.policy)
        let disagreed = SUT.Complexity.classify(suite.evidence(exponent: 0.5, candidates: fits), under: suite.policy)

        #expect(agreed.confidence == confidence)
        #expect(agreed.reasons.isEmpty)
        #expect(agreed.ambiguousWith == (isAmbiguous ? [.quadratic] : []))
        #expect(disagreed.confidence == doubted)
        #expect(disagreed.reasons == [.inconsistentSignals])
    }

    @Test
    func `a single candidate is sure, and a steeper one may deviate more`() {
        let suite = `Test.Complexity Tests`.Classify.self
        let fits = [suite.candidate(.cubic, rSquared: 1, exponent: -10)]
        let result = SUT.Complexity.classify(suite.evidence(exponent: -8, candidates: fits), under: suite.policy)

        #expect(result.confidence == .high)
        #expect(result.reasons.isEmpty)
    }

    @Test
    func `a result is no worse than a bound only when what it may also be is not`() {
        let suite = `Test.Complexity Tests`.Classify.self
        let fits = [suite.candidate(.linear, rSquared: 1), suite.candidate(.quadratic, rSquared: 0.9375)]
        let result = SUT.Complexity.classify(suite.evidence(candidates: fits), under: suite.policy)

        #expect(result.isCompatible(with: .linear) && result.isCompatible(with: .quadratic))
        #expect(!result.isNoWorseThan(.linear))
        #expect(result.isNoWorseThan(.quadratic))
    }
}
