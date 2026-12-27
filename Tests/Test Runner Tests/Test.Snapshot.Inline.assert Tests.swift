#if SwiftSyntax
    import File_System
    import Path
    import Testing
    import Test_Runner_Inline_Snapshot
    import Test_Runner_Test_Support
    import Test_Runner_Dependency

    #if canImport(Darwin)
        import Darwin
    #elseif canImport(Glibc)
        import Glibc
    #elseif os(Windows)
        import ucrt
    #endif

    extension Test::Test.Snapshot.Inline {
        @Suite
        struct `Inline Tests` {
            @Suite struct Unit {}
        }
    }

    extension Test::Test.Snapshot.Inline.`Inline Tests`.Unit {

        @Test(.timeLimit(.minutes(1)))
        func `snapshot registers passing expectation with collector`() async {
            let collector = Test::Test.Expectation.Collector()
            _ = await Test::Test.Expectation.Collector.with(collector) {
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "hello" }, filePath: "/nonexistent/InlineTests.swift")
            }
            let expectations = collector.drain()
            #expect(expectations.count == 1)
            if expectations.count == 1 {
                #expect(expectations[0].isPassing)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `snapshot registers failing expectation with collector`() async {
            let collector = Test::Test.Expectation.Collector()
            _ = await Test::Test.Expectation.Collector.with(collector) {
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "world" }, filePath: "/nonexistent/InlineTests.swift")
            }
            let expectations = collector.drain()
            #expect(expectations.count == 1)
            if expectations.count == 1 {
                #expect(expectations[0].isFailing)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `snapshot registers multiple expectations with collector`() async {
            let collector = Test::Test.Expectation.Collector()
            await Test::Test.Expectation.Collector.with(collector) {
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "hello" }, filePath: "/nonexistent/InlineTests.swift")
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "world" }, filePath: "/nonexistent/InlineTests.swift")
                await snapshot(as: .lines, record: .never, { "foo" }, matches: { "foo" }, filePath: "/nonexistent/InlineTests.swift")
            }
            let expectations = collector.drain()
            #expect(expectations.count == 3)
            if expectations.count == 3 {
                #expect(expectations[0].isPassing)
                #expect(expectations[1].isFailing)
                #expect(expectations[2].isPassing)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `async snapshot registers with collector`() async {
            let collector = Test::Test.Expectation.Collector()
            await Test::Test.Expectation.Collector.with(collector) {
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "hello" }, filePath: "/nonexistent/InlineTests.swift")
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "world" }, filePath: "/nonexistent/InlineTests.swift")
            }
            let expectations = collector.drain()
            #expect(expectations.count == 2)
            if expectations.count == 2 {
                #expect(expectations[0].isPassing)
                #expect(expectations[1].isFailing)
            }
        }
    }

    extension Test::Test.Snapshot.Inline.`Inline Tests`.Unit {
        @Test
        func `the state hands out what was registered, once`() {
            let state = Test::Test.Snapshot.Inline.State()
            func entry(_ path: File.Path, _ actual: Swift.String) -> Test::Test.Snapshot.Inline.State.Entry {
                .init(expected: nil, actual: actual, wasRecording: true, filePath: path, function: "f()", line: 1, column: 1)
            }
            #expect(state.isEmpty)

            state.register(entry("/a.swift", "1"))
            state.register(entry("/a.swift", "2"))
            state.register(entry("/b.swift", "3"))

            #expect(!state.isEmpty)
            #expect(state.drain().mapValues { $0.map(\.actual) } == ["/a.swift": ["1", "2"], "/b.swift": ["3"]])
            #expect(state.isEmpty)
            #expect(state.drain().isEmpty)
        }

        @Test(.timeLimit(.minutes(5)))
        func `the process writes what its inline snapshots recorded when it ends`() async throws {
            try await File.Directory.temporary { dir async throws in
                let path = dir.path / "Sample.swift"
                try File(path).write.atomic((1...5).map { "snapshot(as: .lines) { \($0) }\n" }.joined())
                let file = Swift.String(path)

                await #expect(processExitsWith: .success) { [file = file as Swift.String] in
                    let path = Path(stringLiteral: file)
                    await Test::Test.Expectation.Collector.with(.init()) {
                        await snapshot(as: .lines, record: .all, { "all" }, matches: { "old" }, filePath: path, line: 1)
                        await snapshot(as: .lines, record: .missing, { "missing" }, filePath: path, line: 2)
                        await snapshot(as: .lines, record: .failed, { "absent" }, filePath: path, line: 3)
                        await snapshot(as: .lines, record: .failed, { "failed" }, matches: { "old" }, filePath: path, line: 4)
                        await snapshot(as: .lines, record: .missing, { "kept" }, matches: { "old" }, filePath: path, line: 5)
                    }
                }

                let written = try File(path).read.full { span in
                    span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
                }
                let recorded = ["all", "missing", "absent", "failed"].enumerated().map { index, value in
                    "snapshot(as: .lines) { \(index + 1) } matches: {\n    \"\"\"\n    \(value)\n    \"\"\"\n}\n"
                }
                #expect(written == recorded.joined() + "snapshot(as: .lines) { 5 }\n")
            }
        }

        @Test(.timeLimit(.minutes(5)))
        func `a source that is gone when the process ends is a warning`() async throws {
            let ended = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
                await Test::Test.Expectation.Collector.with(.init()) {
                    _ = await snapshot(as: .lines, record: .all, { "a" }, filePath: "/nonexistent/Gone.swift")
                }
                exit(EXIT_SUCCESS)
            }
            let output = Swift.String(decoding: try #require(ended).standardOutputContent, as: UTF8.self)
            #expect(output.contains("Warning: Failed to write inline snapshots from atexit: "))
        }
    }
#endif
