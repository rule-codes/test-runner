public import JSON
import Time

extension Test.Benchmark.Measurement {
    public struct Coder: JSON.Coding, Sendable {
        let object = JSON.Object(JSON.Member("durations_seconds", JSON.Array(JSON.Number<Double>())))

        public init() {}
    }
}

extension Test.Benchmark.Measurement.Coder {
    public typealias Input = JSON.Span.Stream
    public typealias Output = Test.Benchmark.Measurement
    public typealias Failure = JSON.Error

    public var shape: JSON.Shape { object.shape }

    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Test.Benchmark.Measurement {
        Test.Benchmark.Measurement(
            durations: try object.parse(&input).map { seconds throws(JSON.Error) in try .init(measured: seconds) }
        )
    }

    public func serialize(_ output: borrowing Test.Benchmark.Measurement, into buffer: inout Self.Buffer) throws(JSON.Error) {
        try object.serialize(output.durations.map { $0.in.seconds }, into: &buffer)
    }
}

extension Test.Benchmark.Measurement: JSON.Coded {
    public static var coder: Coder { Coder() }
}
