#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import File_System
    import Snapshot
    import Test
    import Test_Runner_Inline_Snapshot
    import Testing

    extension Allocations {
        private static let faceted = Snapshot.Faceted<Swift.Int, Swift.String>(
            primary: Snapshot.Strategy<Swift.Int, Swift.String>.dump,
            facets: []
        )
        private static let path: File.Path = "a"
        private static let entry = Test::Test.Snapshot.Inline.State.Entry(
            expected: nil,
            actual: "a",
            wasRecording: false,
            filePath: Self.path,
            function: "a",
            line: 1,
            column: 1
        )

        @Test
        func `snapshot(as:) by hand`() {
            Self.record("snapshot(as:named:record:redacting:_:matches:fileID:filePath:line:column:function:)", expected: 9) {
                Benchmark.consume(await snapshot(as: Snapshot.Strategy<Swift.Int, Swift.String>.dump, record: .never, { 1 }, matches: { "- 1\n" }))
            }
        }

        @Test
        func `snapshot(as:named:) by hand`() {
            Self.record("snapshot(as:named:record:redacting:_:fileID:filePath:line:column:function:)", expected: 30) {
                Benchmark.consume(
                    await snapshot(as: Snapshot.Strategy<Swift.Int, Swift.String>.dump, named: "a", record: .never, { 1 })
                )
            }
        }

        @Test
        func `snapshot(of:as:) by hand`() {
            Self.record("snapshot(of:as:named:record:matches:fileID:filePath:line:column:function:)", expected: 31) {
                Benchmark.consume(await snapshot(of: 1, as: Self.faceted, record: .never))
            }
        }

        @Test
        func `verify(of:as:) by hand`() {
            Self.record("verify(of:as:named:record:matches:filePath:line:column:function:)", expected: 19) {
                Benchmark.consume(await verify(of: 1, as: Self.faceted, record: .never))
            }
        }

        @Test
        func `Test.Snapshot.Inline.Rewriter.write(from:) by hand`() {
            Self.record("Test::Test.Snapshot.Inline.Rewriter.write(from:)", expected: 0) {
                do { try Test::Test.Snapshot.Inline.Rewriter.write(from: [:]) } catch {}
            }
        }

        @Test
        func `Test.Snapshot.Inline.State.Entry.init by hand`() {
            Self.record(
                "Test::Test.Snapshot.Inline.State.Entry.init(expected:actual:wasRecording:filePath:function:line:column:)",
                expected: 0
            ) {
                Benchmark.consume(
                    Test::Test.Snapshot.Inline.State.Entry(
                        expected: nil,
                        actual: "a",
                        wasRecording: false,
                        filePath: Self.path,
                        function: "a",
                        line: 1,
                        column: 1
                    )
                )
            }
        }

        @Test
        func `Test.Snapshot.Inline.State.register(_:) by hand`() {
            Self.record("Test::Test.Snapshot.Inline.State.register(_:)", expected: 2) {
                let state = Test::Test.Snapshot.Inline.State()
                state.register(Self.entry)
                Benchmark.consume(state)
            }
        }
    }
#endif
