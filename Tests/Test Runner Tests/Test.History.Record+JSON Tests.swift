import JSON
import Test_Runner_Test_Support
import Testing
import Time

enum `Test.History.Record Tests` {}

extension `Test.History.Record Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Test.History.Record Tests`.Test.Unit {
    @Test
    func `serialize roundtrip preserves all fields`() throws {
        let id = Test::Test.ID.stub("benchTest", module: "MyModule", suite: "MySuite")
        let measurement = Test::Test.Benchmark.Measurement(durations: [
            .milliseconds(10), .milliseconds(12), .milliseconds(11),
        ])
        let environment = Test::Test.Environment.capture()

        let original = Test::Test.History.Record(
            // swiftlint:disable:next force_try
            timestamp: try! Time::Time.Instant(
                secondsSinceUnixEpoch: 1_710_100_000,
                nanosecondFraction: 500_000_000
            ),
            test: id,
            metric: .median,
            value: .milliseconds(11),
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: 3.2,
            outliers: 0
        )

        let roundtripped = try Test::Test.History.Record.coder.parse(try JSON.text(original))

        #expect(
            roundtripped.timestamp
                // swiftlint:disable:next force_try
                == (try! Time::Time.Instant(
                    secondsSinceUnixEpoch: 1_710_100_000,
                    nanosecondFraction: 500_000_000
                ))
        )
        #expect(roundtripped.test.module == "MyModule")
        #expect(roundtripped.test.suite == "MySuite")
        #expect(roundtripped.test.name == "benchTest")
        #expect(roundtripped.measurement.durations.count == 3)
        #expect(roundtripped.coefficientOfVariation == 3.2)
        #expect(roundtripped.outliers == 0)
    }

    @Test
    func `serialize roundtrip preserves metric value`() throws {
        let id = Test::Test.ID.stub("t", module: "M")
        let measurement = Test::Test.Benchmark.Measurement(durations: [
            .milliseconds(50)
        ])
        let environment = Test::Test.Environment.capture()

        let original = Test::Test.History.Record(
            timestamp: Time::Time.Instant(secondsSinceUnixEpoch: 1_710_100_000),
            test: id,
            metric: .p95,
            value: .milliseconds(50),
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: nil,
            outliers: nil
        )

        let roundtripped = try Test::Test.History.Record.coder.parse(try JSON.text(original))

        let diff = abs(roundtripped.value.in.seconds - 0.050)
        #expect(diff < 0.000001)
    }

    @Test
    func `all metric cases roundtrip`() throws {
        let id = Test::Test.ID.stub("t", module: "M")
        let measurement = Test::Test.Benchmark.Measurement(durations: [.seconds(1)])
        let environment = Test::Test.Environment.capture()

        let metrics: [Test::Test.Benchmark.Metric] = [
            .min, .max, .median, .mean, .p50, .p75, .p90, .p95, .p99, .p999,
        ]

        for metric in metrics {
            let record = Test::Test.History.Record(
                timestamp: Time::Time.Instant(secondsSinceUnixEpoch: 1),
                test: id,
                metric: metric,
                value: .seconds(1),
                measurement: measurement,
                environment: environment,
                coefficientOfVariation: nil,
                outliers: nil
            )

            let roundtripped = try Test::Test.History.Record.coder.parse(try JSON.text(record))

            #expect(
                "\(roundtripped.metric)" == "\(metric)",
                "Metric \(metric) did not roundtrip"
            )
        }
    }
}

extension `Test.History.Record Tests`.Test.`Edge Case` {
    @Test
    func `roundtrip with nil suite`() throws {
        let id = Test::Test.ID.stub("t", module: "M")
        let measurement = Test::Test.Benchmark.Measurement(durations: [.seconds(1)])
        let environment = Test::Test.Environment.capture()

        let record = Test::Test.History.Record(
            timestamp: Time::Time.Instant(secondsSinceUnixEpoch: 1),
            test: id,
            metric: .median,
            value: .seconds(1),
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: nil,
            outliers: nil
        )

        let roundtripped = try Test::Test.History.Record.coder.parse(try JSON.text(record))

        #expect(roundtripped.test.suite == nil)
    }

    @Test
    func `roundtrip with nil optional fields`() throws {
        let id = Test::Test.ID.stub("t", module: "M")
        let measurement = Test::Test.Benchmark.Measurement(durations: [.seconds(1)])
        let environment = Test::Test.Environment.capture()

        let record = Test::Test.History.Record(
            timestamp: Time::Time.Instant(secondsSinceUnixEpoch: 1),
            test: id,
            metric: .median,
            value: .seconds(1),
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: nil,
            outliers: nil
        )

        let roundtripped = try Test::Test.History.Record.coder.parse(try JSON.text(record))

        #expect(roundtripped.coefficientOfVariation == nil)
        #expect(roundtripped.outliers == nil)
    }
}

extension `Test.History.Record Tests`.Test.`Edge Case` {
    static func text(ts: Swift.String = "1", value: Swift.String = "1", durations: Swift.String = "1", metric: Swift.String = "max") -> Swift.String {
        #"{"ts":\#(ts),"id":{"m":"M","n":"t"},"metric":"\#(metric)","value_s":\#(value),"durations_s":[\#(durations)],"#
            + #""env":{"architecture":"a","physical_cores":1,"logical_cores":2,"memory_bytes":3,"os":"o","swift_version":"6","optimization":"debug"}}"#
    }

    @Test
    func `a number too large for its field is refused`() {
        for number in ["1e300", "-1e300", "1e400"] {
            #expect(throws: JSON.Error.self) { try Test::Test.History.Record.coder.parse(Self.text(ts: number)) }
            #expect(throws: JSON.Error.self) { try Test::Test.History.Record.coder.parse(Self.text(value: number)) }
            #expect(throws: JSON.Error.self) { try Test::Test.History.Record.coder.parse(Self.text(durations: number)) }
        }
    }

    @Test(arguments: [("-1e-20", -1, 999_999_999), ("-1.5", -2, 500_000_000), ("0", 0, 0), ("9e18", 9_000_000_000_000_000_000, 0)] as [(Swift.String, Int64, Int32)])
    func `a time stamp is read at the nanosecond before it`(text: Swift.String, seconds: Int64, nanoseconds: Int32) throws {
        let record = try Test::Test.History.Record.coder.parse(Self.text(ts: text))

        #expect(record.timestamp.seconds == seconds)
        #expect(record.timestamp.nanoseconds == nanoseconds)
        #expect(record.environment.features == .init(nonisolatedNonsendingByDefault: false, strictMemorySafety: false))
        #expect("\(record.metric)" == "max")
    }

    @Test
    func `an unknown metric is read as the median`() throws {
        #expect("\(try Test::Test.History.Record.coder.parse(Self.text(metric: "mode")).metric)" == "median")
    }
}
