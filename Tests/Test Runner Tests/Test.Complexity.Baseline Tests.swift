import JSON
import Standard_Library_Extensions_Test_Support
import Test_Runner_Test_Support
import Testing

private typealias SUT = Test::Test

enum `Test.Complexity.Baseline Tests` {}

extension `Test.Complexity.Baseline Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct Integration {}
    }
}

extension `Test.Complexity.Baseline Tests`.Test {
    static let defaultSizes = [
        100, 300, 1_000, 3_000, 10_000,
        30_000, 100_000, 300_000, 1_000_000, 3_000_000,
    ]

    fileprivate static func linearEvidence() -> SUT.Benchmark.Complexity.Evidence {
        let points: [(size: Int, metric: Swift.Duration)] = defaultSizes.map { n in
            (size: n, metric: Swift.Duration.seconds(1e-8 * Double(n)))
        }
        return SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant, .logarithmic, .linear, .linearithmic, .quadratic, .cubic]
        )
    }

    fileprivate static func quadraticEvidence() -> SUT.Benchmark.Complexity.Evidence {
        let points: [(size: Int, metric: Swift.Duration)] = defaultSizes.map { n in
            let nD = Double(n)
            return (size: n, metric: Swift.Duration.seconds(1e-12 * nD * nD))
        }
        return SUT.Benchmark.Complexity.evidence(
            from: points,
            classes: [.constant, .logarithmic, .linear, .linearithmic, .quadratic, .cubic]
        )
    }
}

extension `Test.Complexity.Baseline Tests`.Test.Unit {

    @Test
    func `from linear result captures class and exponent`() {
        let evidence = `Test.Complexity.Baseline Tests`.Test.linearEvidence()
        let result = Test::Test.Complexity.classify(evidence)
        let baseline = Test::Test.Complexity.Baseline(result: result)

        #expect(baseline.complexity == .linear)
        #expect(abs(baseline.exponent - 1.0) < 0.2)
        #expect(baseline.confidence != .inconclusive)
        #expect(baseline.rSquared != nil)
        #expect(baseline.rSquared! > 0.9)
    }

    @Test
    func `from inconclusive result has nil class`() {
        let evidence = `Test.Complexity.Baseline Tests`.Test.linearEvidence()
        var policy = Test::Test.Complexity.Policy.default
        policy.minimum.points = 100

        let result = Test::Test.Complexity.classify(evidence, under: policy)
        let baseline = Test::Test.Complexity.Baseline(result: result)

        #expect(baseline.complexity == nil)
        #expect(baseline.confidence == .inconclusive)
        #expect(baseline.rSquared == nil)
    }

    @Test
    func `from quadratic result captures quadratic class`() {
        let evidence = `Test.Complexity.Baseline Tests`.Test.quadraticEvidence()
        let result = Test::Test.Complexity.classify(evidence)
        let baseline = Test::Test.Complexity.Baseline(result: result)

        #expect(baseline.complexity == .quadratic)
        #expect(abs(baseline.exponent - 2.0) < 0.2)
    }
}

extension `Test.Complexity.Baseline Tests`.Test.Unit {

    @Test
    func `class regression detected when class worsens`() {
        let previous = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.0,
            confidence: .high,
            rSquared: 0.99
        )
        let current = Test::Test.Complexity.Baseline(
            complexity: .quadratic,
            exponent: 2.0,
            confidence: .high,
            rSquared: 0.99
        )

        let comparison = Test::Test.Complexity.Baseline.Comparison(
            previous: previous,
            current: current
        )

        #expect(comparison.regressed)
        #expect(!comparison.improved)
        #expect(comparison.changed)
        #expect(comparison.isRegression)
    }

    @Test
    func `class improvement detected when class improves`() {
        let previous = Test::Test.Complexity.Baseline(
            complexity: .quadratic,
            exponent: 2.0,
            confidence: .high,
            rSquared: 0.99
        )
        let current = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.0,
            confidence: .high,
            rSquared: 0.99
        )

        let comparison = Test::Test.Complexity.Baseline.Comparison(
            previous: previous,
            current: current
        )

        #expect(!comparison.regressed)
        #expect(comparison.improved)
        #expect(comparison.changed)
        #expect(!comparison.isRegression)
    }

    @Test
    func `no change when class and exponent are stable`() {
        let previous = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.05,
            confidence: .high,
            rSquared: 0.99
        )
        let current = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.08,
            confidence: .high,
            rSquared: 0.99
        )

        let comparison = Test::Test.Complexity.Baseline.Comparison(
            previous: previous,
            current: current
        )

        #expect(!comparison.regressed)
        #expect(!comparison.improved)
        #expect(!comparison.changed)
        #expect(!comparison.isRegression)
        #expect(!comparison.drift(exceeds: 0.3))
    }

    @Test
    func `exponent drift detected without class change`() {
        let previous = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.0,
            confidence: .high,
            rSquared: 0.99
        )
        let current = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.5,
            confidence: .high,
            rSquared: 0.99
        )

        let comparison = Test::Test.Complexity.Baseline.Comparison(
            previous: previous,
            current: current
        )

        #expect(!comparison.changed)
        #expect(comparison.drift == 0.5)
        #expect(comparison.drift(exceeds: 0.3))
        #expect(comparison.isRegression)
    }

    @Test
    func `confidence degradation detected`() {
        let previous = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.0,
            confidence: .high,
            rSquared: 0.99
        )
        let current = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.0,
            confidence: .low,
            rSquared: 0.90
        )

        let comparison = Test::Test.Complexity.Baseline.Comparison(
            previous: previous,
            current: current
        )

        #expect(comparison.confidenceDegraded)
    }

    @Test
    func `nil class does not trigger regression`() {
        let previous = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.0,
            confidence: .high,
            rSquared: 0.99
        )
        let current = Test::Test.Complexity.Baseline(
            complexity: nil,
            exponent: 0.5,
            confidence: .inconclusive,
            rSquared: nil
        )

        let comparison = Test::Test.Complexity.Baseline.Comparison(
            previous: previous,
            current: current
        )

        #expect(!comparison.regressed)
        #expect(!comparison.improved)
        #expect(comparison.changed)
    }
}

extension `Test.Complexity.Baseline Tests`.Test.Integration {

    @Test
    func `linear baseline survives round trip`() throws {
        let original = Test::Test.Complexity.Baseline(
            complexity: .linear,
            exponent: 1.05,
            confidence: .high,
            rSquared: 0.9987
        )

        let string = try JSON.text(original)
        let restored = try Test::Test.Complexity.Baseline.coder.parse(string)

        #expect(restored.complexity == .linear)
        #expect(abs(restored.exponent - 1.05) < 0.0001)
        #expect(restored.confidence == .high)
        #expect(restored.rSquared != nil)
        #expect(abs(restored.rSquared! - 0.9987) < 0.0001)
    }

    @Test
    func `inconclusive baseline survives round trip`() throws {
        let original = Test::Test.Complexity.Baseline(
            complexity: nil,
            exponent: 0.3,
            confidence: .inconclusive,
            rSquared: nil
        )

        let string = try JSON.text(original)
        let restored = try Test::Test.Complexity.Baseline.coder.parse(string)

        #expect(restored.complexity == nil)
        #expect(abs(restored.exponent - 0.3) < 0.0001)
        #expect(restored.confidence == .inconclusive)
        #expect(restored.rSquared == nil)
    }

    @Test
    func `all confidence levels survive round trip`() throws {
        for confidence in [
            Test::Test.Complexity.Confidence.high,
            .medium,
            .low,
            .inconclusive,
        ] {
            let original = Test::Test.Complexity.Baseline(
                complexity: .quadratic,
                exponent: 2.0,
                confidence: confidence,
                rSquared: 0.99
            )

            let string = try JSON.text(original)
            let restored = try Test::Test.Complexity.Baseline.coder.parse(string)

            #expect(restored.confidence == confidence)
        }
    }

    @Test
    func `all complexity classes survive round trip`() throws {
        for cls in SUT.Benchmark.Complexity.Class.allCases {
            let original = Test::Test.Complexity.Baseline(
                complexity: cls,
                exponent: 1.0,
                confidence: .high,
                rSquared: 0.99
            )

            let string = try JSON.text(original)
            let restored = try Test::Test.Complexity.Baseline.coder.parse(string)

            #expect(restored.complexity == cls)
        }
    }
}

extension `Test.Complexity.Baseline Tests`.Test.Unit {
    fileprivate static func baseline(exponent: Double = 1, confidence: SUT.Complexity.Confidence = .high) -> SUT.Complexity.Baseline {
        .init(complexity: .linear, exponent: exponent, confidence: confidence, rSquared: 0.5)
    }

    @Test(arguments: [
        (SUT.Complexity.Confidence.high, SUT.Complexity.Confidence.medium),
        (.medium, .low),
        (.low, .inconclusive),
    ])
    fileprivate func `each confidence is above the next`(higher: SUT.Complexity.Confidence, lower: SUT.Complexity.Confidence) {
        let (first, second) = (Self.baseline(confidence: higher), Self.baseline(confidence: lower))
        #expect(SUT.Complexity.Baseline.Comparison(previous: first, current: second).confidenceDegraded)
        #expect(!SUT.Complexity.Baseline.Comparison(previous: second, current: first).confidenceDegraded)
        #expect(!SUT.Complexity.Baseline.Comparison(previous: first, current: first).confidenceDegraded)
    }

    @Test
    func `a drift of exactly the tolerance does not exceed it`() {
        let comparison = SUT.Complexity.Baseline.Comparison(previous: Self.baseline(exponent: 1), current: Self.baseline(exponent: 0.5))
        #expect(!comparison.drift(exceeds: 0.5))
        #expect(comparison.drift(exceeds: 0.25))

        let limit = SUT.Complexity.Baseline.Comparison(previous: Self.baseline(exponent: 0), current: Self.baseline(exponent: 0.3))
        #expect(!limit.isRegression)
    }

    @Test
    func `a class or confidence that is not known is read as none`() throws {
        let read = try SUT.Complexity.Baseline.coder.parse(#"{"bestClass":"unheard","exponent":1,"confidence":"unheard"}"#)
        #expect(read == SUT.Complexity.Baseline(complexity: nil, exponent: 1, confidence: .inconclusive, rSquared: nil))
    }

    @Test
    func `the path of a baseline is its key below the root`() {
        #expect(SUT.Complexity.Baseline.path(root: "/base", key: "sort") == "/base/complexity/sort.json")
    }

    @Test(.hang)
    func `a saved baseline is read back, and what is no baseline is none`() throws {
        try File.Directory.temporary { directory in
            let path = SUT.Complexity.Baseline.path(root: directory.path / "new", key: "sort")
            #expect(SUT.Complexity.Baseline.load(at: path) == nil)

            try Self.baseline().save(to: path)
            #expect(SUT.Complexity.Baseline.load(at: path) == Self.baseline())

            try File(path).write.atomic("no baseline")
            #expect(SUT.Complexity.Baseline.load(at: path) == nil)
        }
    }

    @Test(.hang)
    func `a baseline that cannot be written says where`() throws {
        try File.Directory.temporary { directory in
            let file = directory.path / "file"
            try File(file).write.atomic("a file, no directory")

            func failure(_ baseline: SUT.Complexity.Baseline, at path: File.Path) -> SUT.Baseline.Storage.Error? {
                do throws(SUT.Baseline.Storage.Error) {
                    try baseline.save(to: path)
                    return nil
                } catch {
                    return error
                }
            }

            guard case .directoryCreationFailed(file / "below", _) = failure(Self.baseline(), at: file / "below" / "sort.json") else {
                Issue.record("a directory cannot be made below a file")
                return
            }
            guard case .writeFailed(directory.path, _) = failure(Self.baseline(), at: directory.path) else {
                Issue.record("a directory cannot be written as a file")
                return
            }
            let path = directory.path / "sort.json"
            guard case .writeFailed(path, _) = failure(Self.baseline(exponent: .nan), at: path) else {
                Issue.record("JSON has no number for nan")
                return
            }
        }
    }
}
