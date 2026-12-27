import JSON
import Test_Runner_Test_Support
import Testing

extension Test::Test.Benchmark.Measurement.`Measurement Tests` {
    @Suite struct JSON {}
}

extension Test::Test.Benchmark.Measurement.`Measurement Tests`.JSON {
    @Test
    func `serialize and deserialize preserves durations`() throws {
        let original = Test::Test.Benchmark.Measurement(durations: [
            .seconds(1), .seconds(2), .seconds(3),
        ])

        let roundtripped = try Self.roundtrip(original)

        #expect(roundtripped.durations.count == original.durations.count)
        for (a, b) in zip(original.durations, roundtripped.durations) {
            #expect(abs(a.in.seconds - b.in.seconds) < 0.000001)
        }
    }

    @Test
    func `roundtrip with millisecond values`() throws {
        let original = Test::Test.Benchmark.Measurement.with([10, 50, 100, 200, 500])

        let roundtripped = try Self.roundtrip(original)

        #expect(roundtripped.durations.count == 5)
        for (a, b) in zip(original.durations, roundtripped.durations) {
            #expect(abs(a.in.seconds - b.in.seconds) < 0.000001)
        }
    }

    @Test
    func `empty durations roundtrip`() throws {
        let original = Test::Test.Benchmark.Measurement(durations: [])

        let roundtripped = try Self.roundtrip(original)

        #expect(roundtripped.durations.isEmpty)
    }

    @Test
    func `single duration roundtrip`() throws {
        let original = Test::Test.Benchmark.Measurement(durations: [.seconds(42)])

        let roundtripped = try Self.roundtrip(original)

        #expect(roundtripped.durations.count == 1)
        #expect(abs(roundtripped.durations[0].in.seconds - 42.0) < 0.000001)
    }

    @Test
    func `missing key throws error`() {
        #expect(throws: JSON.Error.self) {
            _ = try Test::Test.Benchmark.Measurement.coder.parse("{}")
        }
    }

    static func roundtrip(
        _ original: Test::Test.Benchmark.Measurement
    ) throws -> Test::Test.Benchmark.Measurement {
        var bytes: [UInt8] = []
        try Test::Test.Benchmark.Measurement.coder.serialize(original, into: &bytes)
        return try Test::Test.Benchmark.Measurement.coder.parse(Swift.String(decoding: bytes, as: UTF8.self))
    }
}

extension Test::Test.Benchmark.Measurement {
    @Suite struct `Read Tests` {}
}

extension Test::Test.Benchmark.Measurement.`Read Tests` {
    @Test(arguments: ["1e300", "-1e300", "9e9", "-9e9", "1e400"])
    func `a duration too long to be measured is refused`(seconds: Swift.String) {
        #expect(throws: JSON.Error.self) {
            try Test::Test.Benchmark.Measurement.coder.parse(#"{"durations_seconds":[1,\#(seconds)]}"#)
        }
    }

    @Test
    func `the longest durations still have a mean`() throws {
        let text = #"{"durations_seconds":[\#(Swift.Array(repeating: "8999999999", count: 100).joined(separator: ","))]}"#
        let measurement = try Test::Test.Benchmark.Measurement.coder.parse(text)

        #expect(measurement.mean == .seconds(8_999_999_999))
    }
}
