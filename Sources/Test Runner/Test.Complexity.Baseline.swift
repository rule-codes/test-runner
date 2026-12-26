public import Test

extension Test.Complexity {
    @frozen public struct Baseline {
        public let complexity: Test.Benchmark.Complexity.Class?

        public let exponent: Double

        public let confidence: Confidence

        public let rSquared: Double?

        public init(
            complexity: Test.Benchmark.Complexity.Class?,
            exponent: Double,
            confidence: Confidence,
            rSquared: Double?
        ) {
            self.complexity = complexity
            self.exponent = exponent
            self.confidence = confidence
            self.rSquared = rSquared
        }

        public init(result: Result) {
            self.complexity = result.best?.complexity
            self.exponent = result.evidence.exponent.value
            self.confidence = result.confidence
            self.rSquared = result.best?.regression.rSquared
        }
    }
}

extension Test.Complexity.Baseline: Swift.Equatable {}
extension Test.Complexity.Baseline: Swift.Hashable {}
