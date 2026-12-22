#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import File_System
    import JSON
    import Snapshot
    import Test
    import Test_Runner
    import Testing

    extension Allocations {
        private static let text = "a"
        private static let file: File.Path = "a"
        private static let path: File.Path = "a"
        private static let counter = Test.Snapshot.Counter()
        private static let bytes: [Byte] = [Byte(bitPattern: 1)]

        @Test
        func `Snapshot.Redaction.json(glob:replacement:) by hand`() {
            Self.record("Snapshot.Redaction.json(glob:replacement:)", expected: 3) {
                Benchmark.consume(Snapshot.Redaction<Swift.String>.json(glob: Self.text, replacement: Self.text))
            }
        }

        @Test
        func `Snapshot.Redaction.json(path:replacement:) with a string by hand`() {
            Self.record("Snapshot.Redaction.json(path: Swift.String, replacement: Swift.String)", expected: 3) {
                Benchmark.consume(Snapshot.Redaction<Swift.String>.json(path: Self.text, replacement: Self.text))
            }
        }

        @Test
        func `Snapshot.Redaction.json(path:replacement:) with a function by hand`() {
            Self.record("Snapshot.Redaction.json(path: Swift.String, replacement: (Swift.String) -> Swift.String)", expected: 3) {
                Benchmark.consume(Snapshot.Redaction<Swift.String>.json(path: Self.text, replacement: { _ in Self.text }))
            }
        }

        @Test
        func `Snapshot.Strategy.json by hand`() {
            Self.record("Snapshot.Strategy.json where Input == JSON, Output == Swift.String", expected: 2) {
                Benchmark.consume(Snapshot.Strategy<JSON, Swift.String>.json)
            }
        }

        @Test
        func `Snapshot.Strategy.json(layout:keys:) by hand`() {
            Self.record("Snapshot.Strategy.json(layout: JSON.Layout, keys: JSON.Order) where Input == JSON, Output == Swift.String", expected: 2) {
                Benchmark.consume(Snapshot.Strategy<JSON, Swift.String>.json())
            }
        }

        @Test
        func `Snapshot.Strategy.structural by hand`() {
            Self.record("Snapshot.Strategy.structural where Input == JSON, Output == Swift.String", expected: 2) {
                Benchmark.consume(Snapshot.Strategy<JSON, Swift.String>.structural)
            }
        }

        @Test
        func `Snapshot.Strategy.structural(layout:keys:) by hand`() {
            Self.record("Snapshot.Strategy.structural(layout: JSON.Layout, keys: JSON.Order) where Input == JSON, Output == Swift.String", expected: 2) {
                Benchmark.consume(Snapshot.Strategy<JSON, Swift.String>.structural())
            }
        }

        @Test
        func `Test.Baseline.Recording.current by hand`() {
            Self.record("Test.Baseline.Recording.current", expected: 2) { Benchmark.consume(Test.Baseline.Recording.current) }
        }

        @Test
        func `Test.Baseline.Storage.load(at:) by hand`() {
            Self.record("Test.Baseline.Storage.load(at: File.Path)", expected: 72) {
                Benchmark.consume(Test.Baseline.Storage.load(at: Self.path))
            }
        }

        @Test
        func `Test.Baseline.Storage.root() by hand`() {
            Self.record("Test.Baseline.Storage.root()", expected: 3) { Benchmark.consume(Test.Baseline.Storage.root()) }
        }

        @Test
        func `Test.Complexity.Baseline.load(at:) by hand`() {
            Self.record("Test.Complexity.Baseline.load(at: File.Path)", expected: 19) {
                Benchmark.consume(Test.Complexity.Baseline.load(at: Self.path))
            }
        }

        @Test
        func `Test.Complexity.Baseline.path(root:key:) by hand`() {
            Self.record("Test.Complexity.Baseline.path(root:key:)", expected: 6) {
                Benchmark.consume(Test.Complexity.Baseline.path(key: Self.text))
            }
        }

        @Test
        func `Test.Environment.capture() by hand`() {
            Self.record("Test.Environment.capture()", expected: 2) { Benchmark.consume(Test.Environment.capture()) }
        }

        @Test
        func `Test.Git.capture() by hand`() {
            Self.record("Test.Git.capture()", expected: 1) { Benchmark.consume(Test.Git.capture()) }
        }

        @Test
        func `Test.History.Storage.isEnabled by hand`() {
            Self.record("Test.History.Storage.isEnabled", expected: 2) { Benchmark.consume(Test.History.Storage.isEnabled) }
        }

        @Test
        func `Test.History.Storage.maxRecords by hand`() {
            Self.record("Test.History.Storage.maxRecords", expected: 2) { Benchmark.consume(Test.History.Storage.maxRecords) }
        }

        @Test
        func `Test.History.Storage.load(at:) by hand`() {
            Self.record("Test.History.Storage.load(at: File.Path)", expected: 18) {
                Benchmark.consume(Test.History.Storage.load(at: Self.path))
            }
        }

        @Test
        func `Test.Reporter.json(to:) by hand`() {
            Self.record("Test.Reporter.json(to:)", expected: 1) { Benchmark.consume(Test.Reporter.json()) }
        }

        @Test
        func `Test.Snapshot.Counter.Key.liveValue by hand`() {
            Self.record("Test.Snapshot.Counter.Key.liveValue", expected: 1) { Benchmark.consume(Test.Snapshot.Counter.Key.liveValue) }
        }

        @Test
        func `Test.Snapshot.Counter.Key.testValue by hand`() {
            Self.record("Test.Snapshot.Counter.Key.testValue", expected: 1) { Benchmark.consume(Test.Snapshot.Counter.Key.testValue) }
        }

        @Test
        func `Test.Snapshot.Storage.path by hand`() {
            Self.record(
                "Test.Snapshot.Storage.path(testFilePath:function:name:counter:pathExtension:directory:subdirectory:)",
                expected: 4
            ) {
                Benchmark.consume(
                    Test.Snapshot.Storage.path(
                        testFilePath: Self.file,
                        function: Self.text,
                        name: Self.text,
                        counter: 1,
                        pathExtension: Self.text
                    )
                )
            }
        }

        @Test
        func `Test.Snapshot.Storage.write(bytes:to:) by hand`() {
            Self.record("Test.Snapshot.Storage.write(bytes:to:)", expected: 14) {
                do { try Test.Snapshot.Storage.write(bytes: Self.bytes, to: Self.path) } catch {}
            }
        }

        @Test
        func `Test.Snapshot.with(_:operation:) by hand`() {
            Self.record("Test.Snapshot.with(_: Counter, operation: () throws(E) -> T)", expected: 4) {
                Benchmark.consume(Test.Snapshot.with(Self.counter, operation: { 1 }) as Swift.Int)
            }
        }

        @Test
        func `Test.Snapshot.with(_:operation:) async by hand`() {
            Self.record("Test.Snapshot.with(_: Counter, operation: () async throws(E) -> T)", expected: 4) {
                Benchmark.consume(await Test.Snapshot.with(Self.counter, operation: { 1 }) as Swift.Int)
            }
        }

        @Test
        func `Test.Teardown.register(_:) by hand`() {
            Self.record("Test.Teardown.register(_:)", expected: 2) { Benchmark.consume(Test.Teardown.register({})) }
        }

        @Test
        func `Test.Trait.Collection.Modifier.bug(_:_:) by hand`() {
            Self.record("Test.Trait.Collection.Modifier.bug(_:_:)", expected: 1) {
                Benchmark.consume(Test.Trait.Collection.Modifier.bug(Self.text))
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.disabled(_:) by hand`() {
            Self.record("Test.Trait.Collection.Modifier.disabled(_:)", expected: 1) {
                Benchmark.consume(Test.Trait.Collection.Modifier.disabled())
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.enabled(if:_:) by hand`() {
            Self.record("Test.Trait.Collection.Modifier.enabled(if:_:)", expected: 1) {
                Benchmark.consume(Test.Trait.Collection.Modifier.enabled(if: true))
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.exclusive by hand`() {
            Self.record("Test.Trait.Collection.Modifier.exclusive", expected: 1) {
                Benchmark.consume(Test.Trait.Collection.Modifier.exclusive)
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.exclusive(group:) by hand`() {
            Self.record("Test.Trait.Collection.Modifier.exclusive(group:)", expected: 1) {
                Benchmark.consume(Test.Trait.Collection.Modifier.exclusive(group: Self.text))
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.tag(_:) by hand`() {
            Self.record("Test.Trait.Collection.Modifier.tag(_:)", expected: 1) {
                Benchmark.consume(Test.Trait.Collection.Modifier.tag(Self.text))
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.timed by hand`() {
            Self.record(
                "Test.Trait.Collection.Modifier.timed(iterations:warmup:threshold:metric:baselineTolerance:allocations:)",
                expected: 1
            ) {
                Benchmark.consume(Test.Trait.Collection.Modifier.timed())
            }
        }

        @Test
        func `Test.Trait.Tag.liveValue by hand`() {
            Self.record("Test.Trait.Tag.liveValue", expected: 3) { Benchmark.consume(Test.Trait.Tag.liveValue) }
        }
    }
#endif
