public import JSON

extension Tests.Complexity.Baseline {
    public struct Coder: JSON.Coding, Sendable {
        let object = JSON.Object(
            JSON.Member("bestClass", JSON.Optional(JSON.String()), absent: .some(nil)),
            JSON.Member("exponent", JSON.Number<Double>()),
            JSON.Member("confidence", JSON.String(), absent: Tests.Complexity.Confidence.inconclusive.rawValue),
            JSON.Member("bestRSquared", JSON.Optional(JSON.Number<Double>()), absent: .some(nil))
        )

        public init() {}

        public var shape: JSON.Shape { object.shape }

        public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Tests.Complexity.Baseline {
            let output = try object.parse(&input)
            return Tests.Complexity.Baseline(
                complexity: output.0.flatMap { Test.Benchmark.Complexity.Class(rawValue: $0) },
                exponent: output.1,
                confidence: Tests.Complexity.Confidence(rawValue: output.2) ?? .inconclusive,
                rSquared: output.3
            )
        }

        public func serialize(_ output: borrowing Tests.Complexity.Baseline, into buffer: inout [UInt8]) throws(JSON.Error) {
            try object.serialize(
                (output.complexity?.rawValue, output.exponent, output.confidence.rawValue, output.rSquared),
                into: &buffer
            )
        }
    }
}

extension Tests.Complexity.Baseline: JSON.Coded {
    public static var coder: Coder { Coder() }
}
