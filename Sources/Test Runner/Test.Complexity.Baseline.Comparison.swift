import Test

extension Test.Complexity.Baseline {
    @frozen public struct Comparison {
        public let previous: Test.Complexity.Baseline

        public let current: Test.Complexity.Baseline

        public init(
            previous: Test.Complexity.Baseline,
            current: Test.Complexity.Baseline
        ) {
            self.previous = previous
            self.current = current
        }
    }
}

extension Test.Complexity.Baseline.Comparison {
    public var regressed: Bool {
        guard let prev = previous.complexity,
            let curr = current.complexity
        else { return false }
        return curr > prev
    }

    public var improved: Bool {
        guard let prev = previous.complexity,
            let curr = current.complexity
        else { return false }
        return curr < prev
    }

    public var changed: Bool {
        previous.complexity != current.complexity
    }

    public var drift: Double {
        current.exponent - previous.exponent
    }

    public func drift(exceeds tolerance: Double) -> Bool {
        Swift.abs(drift) > tolerance
    }

    public var confidenceDegraded: Bool {
        current.confidence.order < previous.confidence.order
    }

    public var isRegression: Bool {
        regressed || drift > 0.3
    }
}

extension Test.Complexity.Baseline.Comparison: Swift.Equatable {}
extension Test.Complexity.Baseline.Comparison: Swift.Hashable {}
