public import JSON

extension Test.Complexity.Baseline {
    public struct Coder: JSON.Coding, Sendable {
        let object = JSON.Object(
            JSON.Member("bestClass", JSON.Optional(JSON.String()), absent: .some(nil)),
            JSON.Member("exponent", JSON.Number<Double>()),
            JSON.Member("confidence", JSON.String(), absent: Test.Complexity.Confidence.inconclusive.rawValue),
            JSON.Member("bestRSquared", JSON.Optional(JSON.Number<Double>()), absent: .some(nil))
        )

        public init() {}
    }
}

extension Test.Complexity.Baseline.Coder {
    public typealias Input = JSON.Span.Stream
    public typealias Output = Test.Complexity.Baseline
    public typealias Failure = JSON.Error

    public var shape: JSON.Shape { object.shape }

    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Test.Complexity.Baseline {
        let output = try object.parse(&input)
        return Test.Complexity.Baseline(
            complexity: output.0.flatMap { Test.Benchmark.Complexity.Class(rawValue: $0) },
            exponent: output.1,
            confidence: Test.Complexity.Confidence(rawValue: output.2) ?? .inconclusive,
            rSquared: output.3
        )
    }

    public func serialize(_ output: borrowing Test.Complexity.Baseline, into buffer: inout Self.Buffer) throws(JSON.Error) {
        try object.serialize(
            (output.complexity?.description, output.exponent, output.confidence.description, output.rSquared),
            into: &buffer
        )
    }
}

extension Test.Complexity.Baseline: JSON.Coded {
    public static var coder: Coder { Coder() }
}
