#if SwiftSyntax
    import File_System
    import Snapshot
    import Test_Runner_Dependency
    import Test_Runner_Inline_Snapshot
    import Test_Runner_Test_Support
    import Testing

    extension Test::Test.Snapshot {
        @Suite(.timeLimit(.minutes(1)))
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
#endif
