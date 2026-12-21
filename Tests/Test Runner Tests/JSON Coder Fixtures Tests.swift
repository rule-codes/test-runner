import JSON
import Test_Runner_Test_Support
import Testing
import Time

extension JSON {
    static func text<Value: JSON.Coded>(_ value: Value) throws(JSON.Error) -> Swift::String {
        var bytes: [UInt8] = []
        try Value.coder.serialize(value, into: &bytes)
        return Swift::String(decoding: bytes, as: UTF8.self)
    }
}

extension JSON {
    @Suite
    struct `JSON Tests` {
        static let environment = Test::Test.Environment(
            architecture: "arm64",
            processors: .init(physical: 8, logical: 10),
            memoryBytes: 1024,
            version: .init(system: "Darwin 24.3.0", swift: "6.4"),
            optimization: .init(rawValue: "release"),
            features: .init(nonisolatedNonsendingByDefault: true, strictMemorySafety: false)
        )

        static let environmentText =
            #"{"architecture":"arm64","physical_cores":8,"logical_cores":10,"memory_bytes":1024,"os":"Darwin 24.3.0","#
            + #""swift_version":"6.4","optimization":"release","#
            + #""features":{"NonisolatedNonsendingByDefault":true,"StrictMemorySafety":false},"fingerprint":"arm64-8c-release-nnbd"}"#

        @Test
        func `a measurement is its durations in seconds`() throws {
            let measurement = Test::Test.Benchmark.Measurement(durations: [.milliseconds(500), .milliseconds(250)])
            #expect(try JSON.text(measurement) == #"{"durations_seconds":[0.5,0.25]}"#)
            let read = try Test::Test.Benchmark.Measurement.coder.parse(#"{"durations_seconds":[0.5,0.25]}"#)
            #expect(read.durations == measurement.durations)
        }

        @Test
        func `an environment is its hardware, versions and features`() throws {
            #expect(try JSON.text(Self.environment) == Self.environmentText)
            #expect(try Test::Test.Environment.coder.parse(Self.environmentText) == Self.environment)
            let bare = #"{"architecture":"arm64","physical_cores":8,"logical_cores":10,"memory_bytes":1024,"os":"Darwin 24.3.0","swift_version":"6.4","optimization":"release"}"#
            let read = try Test::Test.Environment.coder.parse(bare)
            #expect(read.features.nonisolatedNonsendingByDefault == false)
            #expect(read.features.strictMemorySafety == false)
        }

        @Test
        func `a complexity baseline is its class, exponent, confidence and fit`() throws {
            let baseline = Test::Test.Complexity.Baseline(complexity: nil, exponent: 1.5, confidence: .high, rSquared: 0.75)
            #expect(try JSON.text(baseline) == #"{"bestClass":null,"exponent":1.5,"confidence":"high","bestRSquared":0.75}"#)
            let read = try Test::Test.Complexity.Baseline.coder.parse(#"{"exponent":2.5}"#)
            #expect(read.complexity == nil)
            #expect(read.exponent == 2.5)
            #expect(read.confidence == .inconclusive)
            #expect(read.rSquared == nil)
        }

        @Test
        func `a history record leaves out what it has not measured`() throws {
            let record = Test::Test.History.Record(
                timestamp: try Time::Time.Instant(secondsSinceUnixEpoch: 1, nanosecondFraction: 500_000_000),
                testID: Test::Test.ID.stub("t", module: "M"),
                metric: .median,
                value: .milliseconds(500),
                measurement: Test::Test.Benchmark.Measurement(durations: [.milliseconds(500)]),
                environment: Self.environment,
                coefficientOfVariation: nil,
                outliers: nil
            )
            let text =
                #"{"ts":1.5,"id":{"m":"M","s":null,"n":"t"},"metric":"median","value_s":0.5,"durations_s":[0.5],"env":"#
                + Self.environmentText + "}"
            #expect(try JSON.text(record) == text)
            let read = try Test::Test.History.Record.coder.parse(text)
            #expect(read.timestamp == record.timestamp)
            #expect(read.testID.module == "M")
            #expect(read.testID.suite == nil)
            #expect(read.environment == Self.environment)
            #expect(read.coefficientOfVariation == nil)
            #expect(read.outliers == nil)
        }

        @Test
        func `a history record writes its variation and outliers`() throws {
            let text =
                #"{"ts":1.5,"id":{"m":"M","s":"S","n":"t"},"metric":"p95","value_s":0.5,"durations_s":[0.5],"env":"#
                + Self.environmentText + #","cv":0.25,"outliers":2}"#
            let read = try Test::Test.History.Record.coder.parse(text)
            #expect(read.coefficientOfVariation == 0.25)
            #expect(read.outliers == 2)
            #expect("\(read.metric)" == "p95")
            #expect(try JSON.text(read) == text)
        }
    }
}
