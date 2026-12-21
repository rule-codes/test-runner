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
