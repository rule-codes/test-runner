import Test_Runner_Test_Support
import Testing
import Time

enum `Test.History.Storage Tests` {}

extension `Test.History.Storage Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Test.History.Storage Tests`.Test.Unit {
    @Test
    func `path includes module and name with jsonl extension`() {
        let root = File.Path(stringLiteral: "/history")
        let id = Test::Test.ID.stub("myTest", module: "MyModule")

        let path = Test::Test.History.Storage.path(
            root: root,
            testID: id,
            fingerprint: "arm64-10c-debug"
        )
        let str = Swift.String(path)

        #expect(str.contains("MyModule"))
        #expect(str.contains("myTest"))
        #expect(str.hasSuffix("arm64-10c-debug.jsonl"))
    }

    @Test
    func `path includes suite when present`() {
        let root = File.Path(stringLiteral: "/history")
        let id = Test::Test.ID.stub("myTest", module: "Mod", suite: "MySuite")

        let path = Test::Test.History.Storage.path(root: root, testID: id, fingerprint: "fp")

        #expect(Swift.String(path).contains("MySuite"))
    }

    @Test
    func `path splits nested suite into components`() {
        let root = File.Path(stringLiteral: "/history")
        let id = Test::Test.ID.stub("myTest", module: "M", suite: "Outer.Inner")

        let path = Test::Test.History.Storage.path(root: root, testID: id, fingerprint: "fp")
        let str = Swift.String(path)

        #expect(str.contains("Outer"))
        #expect(str.contains("Inner"))
    }

    @Test(.timeLimit(.minutes(1)))
    func `append and load roundtrip preserves records`() throws {
        let id = Test::Test.ID.stub("benchTest", module: "Mod")
        let measurement = Test::Test.Benchmark.Measurement(durations: [
            .milliseconds(10), .milliseconds(12), .milliseconds(11),
        ])
        let environment = Test::Test.Environment.capture()

        let record = Test::Test.History.Record(
            timestamp: Time::Time.Instant(secondsSinceUnixEpoch: 1_710_100_000),
            testID: id,
            metric: .median,
            value: .milliseconds(11),
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: 3.2,
            outliers: 0
        )

        try File.Directory.temporary { dir in
            let root = dir.path / "benchmarks"

            try Test::Test.History.Storage.append(record, root: root)

            let records = Test::Test.History.Storage.load(
                root: root,
                testID: id,
                fingerprint: environment.fingerprint
            )

            #expect(records.count == 1)
            #expect(records.first?.testID.name == "benchTest")
            #expect(
                records.first?.timestamp == Time::Time.Instant(secondsSinceUnixEpoch: 1_710_100_000)
            )
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `append accumulates multiple records`() throws {
        let id = Test::Test.ID.stub("t", module: "M")
        let environment = Test::Test.Environment.capture()

        try File.Directory.temporary { dir in
            let root = dir.path / "benchmarks"

            for i in 0..<5 {
                let measurement = Test::Test.Benchmark.Measurement(durations: [
                    .milliseconds(10 + i)
                ])
                let record = Test::Test.History.Record(
                    timestamp: Time::Time.Instant(secondsSinceUnixEpoch: Int64(1_710_100_000 + i)),
                    testID: id,
                    metric: .median,
                    value: .milliseconds(10 + i),
                    measurement: measurement,
                    environment: environment,
                    coefficientOfVariation: nil,
                    outliers: nil
                )
                try Test::Test.History.Storage.append(record, root: root)
            }

            let records = Test::Test.History.Storage.load(
                root: root,
                testID: id,
                fingerprint: environment.fingerprint
            )

            #expect(records.count == 5)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `append creates parent directories`() throws {
        let id = Test::Test.ID.stub("t", module: "Deep")
        let environment = Test::Test.Environment.capture()
        let measurement = Test::Test.Benchmark.Measurement(durations: [.seconds(1)])

        let record = Test::Test.History.Record(
            timestamp: Time::Time.Instant(secondsSinceUnixEpoch: 1),
            testID: id,
            metric: .median,
            value: .seconds(1),
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: nil,
            outliers: nil
        )

        try File.Directory.temporary { dir in
            let root = dir.path / "deep" / "nested" / "benchmarks"
            try Test::Test.History.Storage.append(record, root: root)

            let records = Test::Test.History.Storage.load(
                root: root,
                testID: id,
                fingerprint: environment.fingerprint
            )
            #expect(records.count == 1)
        }
    }
}

extension `Test.History.Storage Tests`.Test.`Edge Case` {
    @Test
    func `load returns empty for nonexistent path`() {
        let path = File.Path(stringLiteral: "/tmp/swift-tests-nonexistent-history-e7f2c4a1.jsonl")
        #expect(Test::Test.History.Storage.load(at: path).isEmpty)
    }

    @Test
    func `path omits suite directory when nil`() {
        let root = File.Path(stringLiteral: "/history")
        let noSuite = Test::Test.ID.stub("test", module: "Mod")
        let withSuite = Test::Test.ID.stub("test", module: "Mod", suite: "S")

        let path1 = Test::Test.History.Storage.path(root: root, testID: noSuite, fingerprint: "fp")
        let path2 = Test::Test.History.Storage.path(root: root, testID: withSuite, fingerprint: "fp")

        #expect(Swift.String(path1).count < Swift.String(path2).count)
    }

    @Test
    func `path uses test ID components directly`() {
        let root = File.Path(stringLiteral: "/history")
        let id = Test::Test.ID.stub("testLogin", module: "AuthModule", suite: "AuthSuite")

        let path = Test::Test.History.Storage.path(root: root, testID: id, fingerprint: "fp")
        let str = Swift.String(path)

        #expect(str.contains("AuthModule"))
        #expect(str.contains("AuthSuite"))
        #expect(str.contains("testLogin"))
        #expect(str.hasSuffix("fp.jsonl"))
    }
}
