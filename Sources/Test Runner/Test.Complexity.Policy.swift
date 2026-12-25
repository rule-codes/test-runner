public import Cardinal
import Product_Macro
public import Test

extension Test.Complexity {
    @Memberwise
    @frozen public struct Policy: Sendable {
        public var candidates: [Test.Benchmark.Complexity.Class]

        public var minimum: (points: Cardinal, scale: Double)

        public var floor: (logLog: Double, candidate: Double)

        public var separation: (high: Double, medium: Double)

        public var exponentConsistencyTolerance: Double

        public var variation: Double
    }
}

extension Test.Complexity.Policy {
    public static var `default`: Self {
        Self(
            candidates: [
                .constant,
                .logarithmic,
                .linear,
                .linearithmic,
                .quadratic,
                .cubic,
            ],
            minimum: (points: 5, scale: 100.0),
            floor: (logLog: 0.80, candidate: 0.85),
            separation: (high: 0.03, medium: 0.01),
            exponentConsistencyTolerance: 0.2,
            variation: 0.10
        )
    }
}
