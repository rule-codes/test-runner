#if SwiftSyntax
    import File_System
    import Standard_Library_Extensions_Test_Support
    import Testing
    import Test_Runner_Inline_Snapshot
    import Test_Runner_Test_Support
    import Test_Runner_Dependency

    extension Test::Test.Snapshot {
        @Suite
        struct `Snapshot Tests` {
            @Suite struct Unit {}
        }
    }

    extension Test::Test.Snapshot.`Snapshot Tests`.Unit {

        @Test(.hang)
        func `snapshot registers passing expectation with collector`() async throws {
            try await File.Directory.temporary { directory async throws in
                let collector = Test::Test.Expectation.Collector()
                _ = await Test::Test.Expectation.Collector.with(collector) {
                    await snapshot(
                        as: .lines,
                        named: "passing",
                        record: .missing,
                        { "hello" },
                        filePath: directory.path / "SnapshotPassingTest.swift",
                        function: "passingTest()"
                    )
                }
                let expectations = collector.drain()
                #expect(expectations.count == 1)
                if expectations.count == 1 {
                    #expect(expectations[0].isPassing)
                }
            }
        }

        @Test(.hang)
        func `snapshot registers failing expectation with collector`() async throws {
            try await File.Directory.temporary { directory async throws in
                let collector = Test::Test.Expectation.Collector()
                _ = await Test::Test.Expectation.Collector.with(collector) {
                    await snapshot(
                        as: .lines,
                        named: "failing",
                        record: .never,
                        { "hello" },
                        filePath: directory.path / "SnapshotFailingTest.swift",
                        function: "failingTest()"
                    )
                }
                let expectations = collector.drain()
                #expect(expectations.count == 1)
                if expectations.count == 1 {
                    #expect(expectations[0].isFailing)
                }
            }
        }

        @Test(.hang)
        func `snapshot registers multiple expectations with collector`() async throws {
            try await File.Directory.temporary { directory async throws in
                let collector = Test::Test.Expectation.Collector()
                await Test::Test.Expectation.Collector.with(collector) {
                    await snapshot(
                        as: .lines,
                        named: "multi-pass",
                        record: .missing,
                        { "hello" },
                        filePath: directory.path / "SnapshotMultipleTest.swift",
                        function: "multipleTest()"
                    )
                    await snapshot(
                        as: .lines,
                        named: "multi-fail",
                        record: .never,
                        { "world" },
                        filePath: directory.path / "SnapshotMultipleFail.swift",
                        function: "multipleFail()"
                    )
                }
                let expectations = collector.drain()
                #expect(expectations.count == 2)
                if expectations.count == 2 {
                    #expect(expectations[0].isPassing)
                    #expect(expectations[1].isFailing)
                }
            }
        }

        @Test(.hang)
        func `record all passes for an inline snapshot as it does for a file-backed one`() async throws {
            try await File.Directory.temporary { directory async throws in
                let collector = Test::Test.Expectation.Collector()
                await Test::Test.Expectation.Collector.with(collector) {
                    await snapshot(
                        as: .lines,
                        record: .all,
                        { "hello" },
                        matches: { "world" },
                        filePath: directory.path / "SnapshotInlineAll.swift",
                        function: "inlineAll()"
                    )
                    await snapshot(
                        as: .lines,
                        named: "record-all",
                        record: .all,
                        { "hello" },
                        filePath: directory.path / "SnapshotFileAll.swift",
                        function: "fileAll()"
                    )
                }
                let expectations = collector.drain()
                #expect(expectations.count == 2)
                if expectations.count == 2 {
                    #expect(expectations[0].isPassing)
                    #expect(expectations[1].isPassing)
                }
            }
        }

        @Test(.hang)
        func `a missing inline snapshot is recorded and passes as a missing file-backed one does`() async throws {
            try await File.Directory.temporary { directory async throws in
                let collector = Test::Test.Expectation.Collector()
                _ = await Test::Test.Expectation.Collector.with(collector) {
                    await snapshot(
                        as: .lines,
                        record: .missing,
                        { "hello" },
                        filePath: directory.path / "SnapshotInlineMissing.swift",
                        function: "inlineMissing()"
                    )
                }
                let expectations = collector.drain()
                #expect(expectations.count == 1)
                if expectations.count == 1 {
                    #expect(expectations[0].isPassing)
                }
            }
        }

        @Test(.hang)
        func `a non-String file-backed snapshot is stored under the configured subdirectory`() async throws {
            try await File.Directory.temporary { directory async throws in
                let filePath = directory.path / "SnapshotSubdirectory.swift"
                let subdirectory = File.Path.Component(unchecked: "Configured")
                let collector = Test::Test.Expectation.Collector()
                await Test::Test.Expectation.Collector.with(collector) {
                    _ = await Test::Test.Snapshot.with(.init(recording: .all, subdirectory: subdirectory)) {
                        await snapshot(
                            as: .bytes,
                            named: "bytes",
                            { [] },
                            filePath: filePath,
                            function: "subdirectory()"
                        )
                    }
                }
                let expectations = collector.drain()
                #expect(expectations.count == 1)
                if expectations.count == 1 {
                    #expect(expectations[0].isPassing)
                }

                let path = Test::Test.Snapshot.Storage.path(
                    testFilePath: filePath,
                    function: "subdirectory()",
                    name: "bytes",
                    counter: 0,
                    pathExtension: "bin",
                    subdirectory: subdirectory
                )
                #expect(Test::Test.Snapshot.Storage.exists(at: path))
            }
        }
    }
#endif
