import Environment
import JSON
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
            test: id,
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
            #expect(records.first?.test.name == "benchTest")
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
                    test: id,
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
            test: id,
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

extension `Test.History.Storage Tests`.Test.`Edge Case` {
    static func record(_ second: Int64) -> Test::Test.History.Record {
        .init(
            timestamp: .init(secondsSinceUnixEpoch: second),
            test: .stub("t", module: "M"),
            metric: .median,
            value: .seconds(1),
            measurement: .init(durations: [.seconds(1)]),
            environment: .capture(),
            coefficientOfVariation: nil,
            outliers: nil
        )
    }

    @Test(.timeLimit(.minutes(1)))
    func `the environment turns the history off and bounds it`() async {
        await #expect(processExitsWith: .success) {
            precondition(Test::Test.History.Storage.isEnabled)
            precondition(Test::Test.History.Storage.maxRecords == nil)
            for (value, enabled) in [("FALSE", false), ("true", true), ("", true)] {
                try Environment.write("SWIFT_BENCHMARK_HISTORY", to: value)
                precondition(Test::Test.History.Storage.isEnabled == enabled, value)
            }
            for (value, bound) in [("1", 1), ("0", nil), ("-1", nil), ("many", nil)] as [(Swift.String, Int?)] {
                try Environment.write("SWIFT_BENCHMARK_HISTORY_MAX", to: value)
                precondition(Test::Test.History.Storage.maxRecords == bound, value)
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a bounded history keeps the records with the latest time stamps, in order`() async {
        await #expect(processExitsWith: .success) {
            try Environment.write("SWIFT_BENCHMARK_HISTORY_MAX", to: "2")
            try File.Directory.temporary { directory in
                let path = Test::Test.History.Storage.path(
                    root: directory.path,
                    testID: Self.record(0).test,
                    fingerprint: Test::Test.Environment.capture().fingerprint
                )
                func seconds() -> [Int64] { Test::Test.History.Storage.load(at: path).map(\.timestamp.seconds) }

                for second in [3, 1] { try Test::Test.History.Storage.append(Self.record(Int64(second)), root: directory.path) }
                precondition(seconds() == [3, 1], "a history within its bound is left as it is")
                try Test::Test.History.Storage.append(Self.record(2), root: directory.path)
                precondition(seconds() == [2, 3], "\(seconds())")
                try Test::Test.History.Storage.append(Self.record(4), root: directory.path)
                precondition(seconds() == [3, 4], "\(seconds())")
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a line that holds no record is passed over`() throws {
        try File.Directory.temporary { directory in
            let path = directory.path / "h.jsonl"
            let line = try JSON.text(Self.record(5))
            try File(path).write.atomic("\(line)\n{\n\n\(line)")

            #expect(Test::Test.History.Storage.load(at: path).map(\.timestamp.seconds) == [5, 5])
            #expect(Test::Test.History.Storage.load(at: directory.path).isEmpty)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a record that cannot be stored gives an error that names the path`() async throws {
        try File.Directory.temporary { directory in
            let file = directory.path / "file"
            try File(file).write.atomic("x")
            #expect(throws: Test::Test.History.Storage.Error.self) { try Test::Test.History.Storage.append(Self.record(1), root: file) }

            let path = Test::Test.History.Storage.path(
                root: directory.path,
                testID: Self.record(1).test,
                fingerprint: Test::Test.Environment.capture().fingerprint
            )
            try File.Directory(path).create.recursive()
            let error = #expect(throws: Test::Test.History.Storage.Error.self) {
                try Test::Test.History.Storage.append(Self.record(1), root: directory.path)
            }
            var failed: File.Path?
            if case .writeFailed(let place, _)? = error { failed = place }
            #expect(failed == path)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a record that has no JSON is not stored`() throws {
        let record = Test::Test.History.Record(
            timestamp: .init(secondsSinceUnixEpoch: 1),
            test: .stub("t", module: "M"),
            metric: .median,
            value: .seconds(1),
            measurement: .init(durations: []),
            environment: .capture(),
            coefficientOfVariation: .nan,
            outliers: nil
        )
        try File.Directory.temporary { directory in
            #expect(throws: Test::Test.History.Storage.Error.self) { try Test::Test.History.Storage.append(record, root: directory.path) }
        }
    }
}

#if os(Linux)
    extension `Test.History.Storage Tests`.Test.`Edge Case` {
        @Test(.timeLimit(.minutes(1)))
        func `a history whose path leaves no room for a shorter copy beside it keeps every record`() async {
            await #expect(processExitsWith: .success) {
                try Environment.write("SWIFT_BENCHMARK_HISTORY_MAX", to: "1")
                let record = Self.record(1)
                func path(_ root: File.Path) -> File.Path {
                    Test::Test.History.Storage.path(root: root, testID: record.test, fingerprint: record.environment.fingerprint)
                }
                try File.Directory.temporary { directory in
                    var names: [Int] = []
                    var room = 4_090 - path(directory.path).count
                    while room > 1 {
                        let length = room > 201 ? 200 : room - 1
                        names.append(length)
                        room -= length + 1
                    }
                    let root = names.reduce(directory.path) {
                        $0 / File.Path.Component(unchecked: Swift.String(repeating: "d", count: $1))
                    }

                    try Test::Test.History.Storage.append(record, root: root)
                    try Test::Test.History.Storage.append(Self.record(2), root: root)

                    precondition(Test::Test.History.Storage.load(at: path(root)).map(\.timestamp.seconds) == [1, 2])
                }
            }
        }
    }
#endif
