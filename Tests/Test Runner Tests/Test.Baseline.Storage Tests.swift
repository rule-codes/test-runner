import Environment
import Test_Runner_Test_Support
import Testing

enum `Test.Baseline.Storage Tests` {}

extension `Test.Baseline.Storage Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Test.Baseline.Storage Tests`.Test.Unit {
    @Test
    func `path includes module and name`() {
        let root = File.Path(stringLiteral: "/baselines")
        let id = Test::Test.ID.stub("myTest", module: "MyModule")

        let path = Test::Test.Baseline.Storage.path(
            root: root,
            testID: id,
            fingerprint: "arm64-10c-debug"
        )
        let str = Swift.String(path)

        #expect(str.contains("MyModule"))
        #expect(str.contains("myTest"))
        #expect(str.hasSuffix("arm64-10c-debug.json"))
    }

    @Test
    func `path includes suite when present`() {
        let root = File.Path(stringLiteral: "/baselines")
        let id = Test::Test.ID.stub("myTest", module: "Mod", suite: "MySuite")

        let path = Test::Test.Baseline.Storage.path(root: root, testID: id, fingerprint: "fp")

        #expect(Swift.String(path).contains("MySuite"))
    }

    @Test
    func `path splits nested suite into components`() {
        let root = File.Path(stringLiteral: "/baselines")
        let id = Test::Test.ID.stub("myTest", module: "M", suite: "Outer.Inner")

        let path = Test::Test.Baseline.Storage.path(root: root, testID: id, fingerprint: "fp")
        let str = Swift.String(path)

        #expect(str.contains("Outer"))
        #expect(str.contains("Inner"))
    }

    @Test
    func `path uses fingerprint as json filename`() {
        let root = File.Path(stringLiteral: "/base")
        let id = Test::Test.ID.stub("t", module: "M")

        let path = Test::Test.Baseline.Storage.path(
            root: root,
            testID: id,
            fingerprint: "arm64-10c-debug-nnbd-sms"
        )

        #expect(Swift.String(path).hasSuffix("arm64-10c-debug-nnbd-sms.json"))
    }

    @Test(.timeLimit(.minutes(1)))
    func `save and load roundtrip preserves durations`() throws {
        let measurement = Test::Test.Benchmark.Measurement(durations: [
            .seconds(1), .seconds(2), .seconds(3),
        ])

        try File.Directory.temporary { dir in
            let path = dir.path / "module" / "test" / "fp.json"
            try Test::Test.Baseline.Storage.save(measurement, to: path)

            let loaded = Test::Test.Baseline.Storage.load(at: path)
            #expect(loaded != nil)

            if let loaded {
                #expect(loaded.durations.count == 3)
                for (original, roundtripped) in zip(measurement.durations, loaded.durations) {
                    let diff = abs(original.in.seconds - roundtripped.in.seconds)
                    #expect(diff < 0.000001)
                }
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `save creates parent directories`() throws {
        let measurement = Test::Test.Benchmark.Measurement(durations: [.seconds(1)])

        try File.Directory.temporary { dir in
            let path = dir.path / "deep" / "nested" / "dir" / "fp.json"
            try Test::Test.Baseline.Storage.save(measurement, to: path)
            #expect(Test::Test.Baseline.Storage.load(at: path) != nil)
        }
    }
}

extension `Test.Baseline.Storage Tests`.Test.`Edge Case` {
    @Test
    func `path omits suite directory when nil`() {
        let root = File.Path(stringLiteral: "/baselines")
        let noSuite = Test::Test.ID.stub("test", module: "Mod")
        let withSuite = Test::Test.ID.stub("test", module: "Mod", suite: "S")

        let path1 = Test::Test.Baseline.Storage.path(root: root, testID: noSuite, fingerprint: "fp")
        let path2 = Test::Test.Baseline.Storage.path(root: root, testID: withSuite, fingerprint: "fp")

        #expect(Swift.String(path1).count < Swift.String(path2).count)
    }

    @Test
    func `path uses test ID components directly`() {
        let root = File.Path(stringLiteral: "/baselines")
        let id = Test::Test.ID.stub("testLogin", module: "AuthModule", suite: "AuthSuite")

        let path = Test::Test.Baseline.Storage.path(root: root, testID: id, fingerprint: "fp")
        let str = Swift.String(path)

        #expect(str.contains("AuthModule"))
        #expect(str.contains("AuthSuite"))
        #expect(str.contains("testLogin"))
        #expect(str.hasSuffix("fp.json"))
    }

    @Test
    func `load returns nil for nonexistent path`() {
        let path = File.Path(stringLiteral: "/tmp/swift-tests-nonexistent-e7f2c4a1.json")
        #expect(Test::Test.Baseline.Storage.load(at: path) == nil)
    }
}

extension `Test.Baseline.Storage Tests`.Test.`Edge Case` {
    @Test(arguments: [
        ("a/b", "%a%2Fb"), ("a\u{0}", "%a%00"), ("a\nb", "%a%0Ab"), ("", "%"), (".", "%%2E"), ("..", "%%2E%2E"), ("100%", "%100%25"),
        ("%", "%%25"), ("a b", "a b"),
    ])
    func `any name of a test becomes one folder of its own`(name: Swift.String, folder: Swift.String) {
        let id = Test::Test.ID.stub(name, module: "M", suite: "S.\(name.replacing(".", with: ""))x")

        let baseline = Test::Test.Baseline.Storage.path(root: "/r", testID: id, fingerprint: "fp").portable
        let history = Test::Test.History.Storage.path(root: "/r", testID: id, fingerprint: "fp").portable

        #expect(baseline.hasPrefix("/r/M/S/"))
        #expect(baseline.split(separator: "/").count == 6)
        #expect(baseline.hasSuffix("/\(folder)/fp.json"))
        #expect(history.hasSuffix("/\(folder)/fp.jsonl"))
    }

    @Test(.timeLimit(.minutes(1)))
    func `a baseline that is no JSON is no baseline, and one with a duration out of range neither`() throws {
        try File.Directory.temporary { directory in
            let path = directory.path / "fp.json"
            try File(path).write.atomic("{")
            #expect(Test::Test.Baseline.Storage.load(at: path) == nil)

            try File(path).write.atomic(#"{"durations_seconds":[1e300]}"#)
            #expect(Test::Test.Baseline.Storage.load(at: path) == nil)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `the root is the folder the environment names, and else the default`() async {
        await #expect(processExitsWith: .success) {
            precondition(Test::Test.Baseline.Storage.root() == ".benchmarks")
            for (value, root) in [("/tmp/b", "/tmp/b"), ("", ".benchmarks"), ("a\nb", ".benchmarks")] as [(Swift.String, File.Path)] {
                try Environment.write("SWIFT_BENCHMARK_DIR", to: value)
                precondition(Test::Test.Baseline.Storage.root() == root, value)
            }
        }
    }
}

extension `Test.Baseline.Storage Tests`.Test.`Edge Case` {
    @Test(.timeLimit(.minutes(1)))
    func `a baseline in the place of a folder is not written and says where`() throws {
        try File.Directory.temporary { directory in
            let error = #expect(throws: Test::Test.Baseline.Storage.Error.self) {
                try Test::Test.Baseline.Storage.save(.init(durations: [.seconds(1)]), to: directory.path)
            }
            var failed: File.Path?
            if case .writeFailed(let path, _)? = error { failed = path }
            #expect(failed == directory.path)
        }
    }
}
