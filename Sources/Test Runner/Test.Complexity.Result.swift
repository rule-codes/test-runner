import Product_Macro
public import Test

extension Test.Complexity {
    @Memberwise
    @frozen public struct Result: Sendable {
        public let evidence: Test.Benchmark.Complexity.Evidence

        public let best: Test.Benchmark.Complexity.Candidate.Fit?

        public let confidence: Confidence

        public let ambiguousWith: [Test.Benchmark.Complexity.Class]

        public let reasons: [Reason]
    }
}

extension Test.Complexity.Result {
    public func isCompatible(
        with candidate: Test.Benchmark.Complexity.Class
    ) -> Bool {
        if best?.complexity == candidate { return true }
        if ambiguousWith.contains(candidate) { return true }
        return false
    }

    public func isNoWorseThan(
        _ bound: Test.Benchmark.Complexity.Class
    ) -> Bool {
        guard let best else { return false }
        if best.complexity > bound { return false }
        return ambiguousWith.allSatisfy { $0 <= bound }
    }
}
