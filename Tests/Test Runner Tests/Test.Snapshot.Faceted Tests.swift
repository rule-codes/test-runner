#if SwiftSyntax
    import File_System
    import Snapshot
    import Test_Runner_Dependency
    import Test_Runner_Inline_Snapshot
    import Test_Runner_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    extension Test::Test.Snapshot {
        @Suite(.hang)
        struct `Faceted Tests` {
            static let faceted = Snapshot.Faceted<Swift.String, Swift.String>(
                primary: .lines,
                facets: [
                    .init(name: "upper", strategy: Snapshot.Strategy<Swift.String, Swift.String>.lines.pullback { $0.uppercased() })
                ]
            )
        }
    }

    extension Test::Test.Snapshot.`Faceted Tests` {
        @Test
        func `each facet is compared with its own reference`() async throws {
            try await File.Directory.temporary { dir async throws in
                let file = dir.path / "FacetedTests.swift"
                func check(_ value: Swift.String, record: Test::Test.Snapshot.Recording) async -> Test::Test.Expectation {
                    await snapshot(of: value, as: Self.faceted, named: "word", record: record, filePath: .init(stringLiteral: Swift.String(file)))
                }

                #expect(await check("hello", record: .missing).isPassing)
                #expect(File(dir.path / ".snapshots" / "word.upper.txt").stat.exists)
                #expect(await check("hello", record: .never).isPassing)
                let other = await Test::Test.Expectation.Collector.with(.init()) { () async -> Test::Test.Expectation in await check("other", record: .never) }
                #expect(other.isFailing)
            }
        }

        @Test
        func `an inline facet is compared with its closure`() async throws {
            try await File.Directory.temporary { dir async throws in
                let file = Swift.String(dir.path / "FacetedTests.swift")
                let matching = await snapshot(of: "hello", as: Self.faceted, record: .missing, matches: ["upper": { "HELLO" }], filePath: .init(stringLiteral: file))
                let differing = await Test::Test.Expectation.Collector.with(.init()) { () async -> Test::Test.Expectation in
                    await snapshot(of: "hello", as: Self.faceted, record: .never, matches: ["upper": { "BYE" }], filePath: .init(stringLiteral: file))
                }

                #expect(matching.isPassing)
                #expect(differing.isFailing)
            }
        }

        @Test
        func `redactions apply to inline and to named snapshots`() async throws {
            try await File.Directory.temporary { dir async throws in
                let file = Swift.String(dir.path / "RedactedTests.swift")
                let redaction = Snapshot.Redaction<Swift.String>.json(path: "at", replacement: "<time>")
                let inline = await Test::Test.Expectation.Collector.with(.init()) { () async -> Test::Test.Expectation in
                    await snapshot(
                        as: .lines,
                        record: .never,
                        redacting: [redaction],
                        { #"{"at":"12:00"}"# },
                        matches: { "{\n  \"at\": \"<time>\"\n}" },
                        filePath: .init(stringLiteral: file)
                    )
                }
                _ = await snapshot(as: .lines, named: "redacted", record: .all, redacting: [redaction], { #"{"at":"12:00"}"# }, filePath: .init(stringLiteral: file))
                let written = try File(dir.path / ".snapshots" / "redacted.txt").read.full { span in
                    span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
                }

                #expect(inline.isPassing)
                #expect(written.contains("<time>") && !written.contains("12:00"))
            }
        }

        @Test
        func `a mismatch records the actual value and the difference as attachments`() async throws {
            try await File.Directory.temporary { dir async throws in
                let file = Swift.String(dir.path / "AttachedTests.swift")
                let collector = Test::Test.Attachment.Collector()
                _ = await snapshot(as: .lines, named: "word", record: .all, { "one" }, filePath: .init(stringLiteral: file))
                let outcome = await Test::Test.Expectation.Collector.with(.init()) { () async -> Test::Test.Expectation in
                    await Test::Test.Attachment.with(collector) { () async -> Test::Test.Expectation in
                        await snapshot(as: .lines, named: "word", record: .never, { "two" }, filePath: .init(stringLiteral: file))
                    }
                }

                #expect(outcome.isFailing)
                #expect(collector.drain().map(\.name) == ["actual.txt", "snapshot-diff.txt"])
            }
        }
    }

    extension Test::Test.Snapshot.`Faceted Tests` {
        private static func text(at path: File.Path) throws -> Swift.String {
            try File(path).read.full { span in
                span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
            }
        }

        private static func message(_ operation: () async -> Test::Test.Expectation) async -> Swift.String? {
            await Test::Test.Expectation.Collector.with(.init(), operation: operation).failure?.message.plain
        }

        @Test
        func `an unnamed faceted snapshot stores each facet under its own name and says which one differs`() async throws {
            try await File.Directory.temporary { dir async throws in
                let file = Swift.String(dir.path / "FacetedTests.swift")
                _ = await snapshot(of: "hello", as: Self.faceted, record: .all, filePath: .init(stringLiteral: file))
                #expect(try Self.text(at: dir.path / ".snapshots" / "primary.txt") == "hello")
                #expect(try Self.text(at: dir.path / ".snapshots" / "upper.txt") == "HELLO")

                try File(dir.path / ".snapshots" / "upper.txt").write.atomic("BYE")
                let message = await Self.message {
                    await snapshot(of: "hello", as: Self.faceted, record: .never, filePath: .init(stringLiteral: file))
                }
                #expect(message?.hasPrefix("[upper] Snapshot does not match reference at: ") == true)
            }
        }

        @Test
        func `a named snapshot follows its record mode`() async throws {
            try await File.Directory.temporary { dir async throws in
                let file = Swift.String(dir.path / "ModeTests.swift")
                let stored = dir.path / ".snapshots" / "word.txt"
                func check(_ value: Swift.String, _ mode: Test::Test.Snapshot.Recording) async -> Swift.String? {
                    let name: Swift.String? = "word"
                    return await Self.message {
                        await snapshot(as: .lines, named: name, record: mode, { value }, filePath: .init(stringLiteral: file))
                    }
                }

                #expect(await check("one", .never)?.hasPrefix("No reference snapshot at: ") == true)
                #expect(await check("one", .failed) == nil)
                #expect(try Self.text(at: stored) == "one")
                #expect(await check("one", .missing) == nil)
                #expect(await check("two", .missing)?.hasPrefix("Snapshot does not match reference at: ") == true)
                #expect(try Self.text(at: stored) == "one")
                #expect(await check("two", .failed) != nil)
                #expect(try Self.text(at: stored) == "two")
                #expect(await check("two", .failed) == nil)
            }
        }

        @Test
        func `an inline snapshot follows its record mode`() async {
            func check(_ mode: Test::Test.Snapshot.Recording, _ expected: (() -> Swift.String)?) async -> Swift.String? {
                await Self.message {
                    await snapshot(as: .lines, record: mode, { "a\nb\nc" }, matches: expected, filePath: "/nonexistent/InlineModeTests.swift")
                }
            }

            #expect(await check(.never, nil) == "No inline snapshot found. Run with record mode '.missing' or '.all'.")
            #expect(await check(.failed, nil) == nil)
            #expect(await check(.failed) { "a\nb\nc" } == nil)
            #expect(await check(.missing) { "a\nb\nc" } == nil)
            #expect(await check(.failed) { "a\nx\nc" }?.hasPrefix("Inline snapshot mismatch. Updated recorded. Re-run to assert.\n") == true)
            let differing = await check(.missing) { "a\nx\nc" }
            #expect(
                differing == """
                    Inline snapshot does not match.
                    1 removed, 1 added

                    @@ -1,3 +1,3 @@
                     a
                    -x
                    +b
                     c
                    """
            )
        }

        @Test
        func `a snapshot is either named or inline`() async {
            let message = await Self.message {
                await snapshot(as: .lines, named: "word", { "one" }, matches: { "one" }, filePath: "/nonexistent/BothTests.swift")
            }
            #expect(message == "Cannot combine 'named:' (file-backed) with 'matches:' (inline). Remove one.")
        }

        @Test
        func `a strategy of its own decides what a difference is and how a reference is read`() async throws {
            try await File.Directory.temporary { dir async throws in
                let file = Swift.String(dir.path / "StrategyTests.swift")
                let summary = Snapshot.Strategy<Swift.String, Swift.String>(suffix: nil, representation: .text, comparison: .equality(summary: "not equal"))
                let tolerant = Snapshot.Strategy<Swift.String, Swift.String>(suffix: nil, representation: .text, comparison: .init { _, _ in nil })
                let unreadable = Snapshot.Strategy<Swift.String, Swift.String>(
                    suffix: nil,
                    representation: .init(encode: { Array($0.utf8) }, decode: { _ in nil }),
                    comparison: .equality()
                )
                let attachments = Test::Test.Attachment.Collector()
                func check(_ value: Swift.String, _ strategy: Snapshot.Strategy<Swift.String, Swift.String>, _ mode: Test::Test.Snapshot.Recording = .never) async -> Swift.String? {
                    await Self.message {
                        await Test::Test.Attachment.with(attachments) { () async -> Test::Test.Expectation in
                            await snapshot(as: strategy, named: "word", record: mode, { value }, filePath: .init(stringLiteral: file))
                        }
                    }
                }

                #expect(await check("one", summary, .all) == nil)
                #expect(try Self.text(at: dir.path / ".snapshots" / "word") == "one")
                #expect(await check("two", tolerant) == nil)
                #expect(attachments.drain().isEmpty)
                #expect(await check("two", unreadable)?.hasPrefix("Failed to deserialize reference snapshot at: ") == true)
                #expect(await check("two", summary)?.hasSuffix("\nnot equal") == true)
                #expect(attachments.drain().map(\.name) == ["actual.bin", "snapshot-diff.txt"])
            }
        }

        @Test
        func `a snapshot that cannot be written fails`() async throws {
            try await File.Directory.temporary { dir async throws in
                try File(dir.path / ".snapshots").write.atomic("a file, not a directory")
                let file = Swift.String(dir.path / "WriteTests.swift")
                let message = await Self.message {
                    await snapshot(as: .lines, named: "word", record: .all, { "one" }, filePath: .init(stringLiteral: file))
                }
                #expect(message?.hasPrefix("Failed to write snapshot: ") == true)
            }
        }
    }

    extension Test::Test.Snapshot.`Faceted Tests` {
        @Test
        func `a value that cannot be captured fails its test and writes no reference`() async throws {
            let failing = Snapshot.Strategy<Double, Swift.String>.json
            let facets = Snapshot.Faceted<Double, Swift.String>(primary: .description(), facets: [.init(name: "json", strategy: failing)])
            try await File.Directory.temporary { dir async throws in
                let file = File.Path(stringLiteral: Swift.String(dir.path / "FailingTests.swift"))
                func message(_ run: () async -> Test::Test.Expectation) async -> Swift.String {
                    await Test::Test.Expectation.Collector.with(.init()) { () async -> Test::Test.Expectation in await run() }.failure?.message.plain ?? ""
                }

                let inline = await message { await snapshot(as: failing, record: .all, { Double.nan }, filePath: file) }
                let bytes = await message {
                    await snapshot(
                        as: Snapshot.Strategy<Double, [UInt8]>(suffix: "bin", representation: .bytes, comparison: .equality()) {
                            (_: Double) throws(Snapshot.Error) -> [UInt8] in throw Snapshot.Error("none")
                        },
                        named: "n",
                        record: .all,
                        { 1 },
                        filePath: file
                    )
                }
                let primary = await message {
                    await snapshot(of: Double.nan, as: .init(primary: failing, facets: []), record: .all, filePath: file)
                }
                let facet = await message { await snapshot(of: Double.nan, as: facets, record: .all, filePath: file) }

                #expect(inline.hasPrefix("Failed to capture snapshot: Double could not be written as JSON"))
                #expect(bytes == "Failed to capture snapshot: none")
                #expect(primary.hasPrefix("[primary] Failed to capture snapshot: "))
                #expect(facet.hasPrefix("[json] Failed to capture snapshot: "))
                #expect(!File(dir.path / ".snapshots" / "n.bin").stat.exists)
            }
        }
    }
#endif
