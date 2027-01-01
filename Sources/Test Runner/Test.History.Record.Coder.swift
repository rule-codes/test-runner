import Cardinal
public import JSON
import Source
import Time

extension Test.History.Record {
    public struct Coder: JSON.Coding, Sendable {
        let object = JSON.Object(
            JSON.Member("ts", JSON.Number<Double>()),
            JSON.Member(
                "id",
                JSON.Object(
                    JSON.Member("m", JSON.String()),
                    JSON.Member("s", JSON.Optional(JSON.String()), absent: .some(nil)),
                    JSON.Member("n", JSON.String())
                )
            ),
            JSON.Member("metric", JSON.String()),
            JSON.Member("value_s", JSON.Number<Double>()),
            JSON.Member("durations_s", JSON.Array(JSON.Number<Double>())),
            JSON.Member("env", Test.Environment.coder),
            JSON.Member("cv", JSON.Optional(JSON.Number<Double>(), nulls: .omitted), absent: .some(nil)),
            JSON.Member("outliers", JSON.Optional(JSON.Number<Int>(), nulls: .omitted), absent: .some(nil))
        )

        public init() {}
    }
}

extension Test.History.Record.Coder {
    public typealias Input = JSON.Span.Stream
    public typealias Output = Test.History.Record
    public typealias Failure = JSON.Error

    public var shape: JSON.Shape { object.shape }

    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Test.History.Record {
        let output = try object.parse(&input)
        let whole = output.0.rounded(.down)
        guard let seconds = Int64(exactly: whole) else {
            throw .typeMismatch(expected: "a time stamp in seconds", got: "\(output.0)")
        }
        let id = output.1
        return Test.History.Record(
            timestamp: Time::Time.Instant(
                _unchecked: (),
                secondsSinceUnixEpoch: seconds,
                nanosecondFraction: Int32(Swift.min((output.0 - whole) * 1_000_000_000, 999_999_999))
            ),
            test: Test.ID(
                module: id.0,
                suite: id.1,
                name: id.2,
                sourceLocation: Source.Location(fileID: "\(id.0)/history", filePath: nil, line: 0, column: 0)
            ),
            metric: Self.metric(output.2),
            value: try .init(measured: output.3),
            measurement: Test.Benchmark.Measurement(
                durations: try output.4.map { seconds throws(JSON.Error) in try .init(measured: seconds) }
            ),
            environment: output.5,
            coefficientOfVariation: output.6,
            outliers: output.7.map { Cardinal(UInt(clamping: $0)) }
        )
    }

    public func serialize(_ output: borrowing Test.History.Record, into buffer: inout Self.Buffer) throws(JSON.Error) {
        let seconds = Double(output.timestamp.seconds) + Double(output.timestamp.nanoseconds) / 1_000_000_000
        try object.serialize(
            (
                seconds,
                (output.test.module, output.test.suite, output.test.name),
                "\(output.metric)",
                output.value.in.seconds,
                output.measurement.durations.map { $0.in.seconds },
                output.environment,
                output.coefficientOfVariation,
                output.outliers.map { Int(clamping: $0) }
            ),
            into: &buffer
        )
    }

    static func metric(_ text: Swift.String) -> Test.Benchmark.Metric {
        switch text {
        case "min": .min
        case "max": .max
        case "median": .median
        case "mean": .mean
        case "p50": .p50
        case "p75": .p75
        case "p90": .p90
        case "p95": .p95
        case "p99": .p99
        case "p999": .p999
        default: .median
        }
    }
}

extension Test.History.Record: JSON.Coded {
    public static var coder: Coder { Coder() }
}
