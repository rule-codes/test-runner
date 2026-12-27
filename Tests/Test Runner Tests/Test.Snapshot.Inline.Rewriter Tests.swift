#if SwiftSyntax
    import File_System
    import File_System_Test_Support
    import Testing

    @testable import Test_Runner_Inline_Snapshot

    @Suite
    struct `Test.Snapshot.Inline.Rewriter Tests` {
        @Test
        func `plain Text`() {
            #expect(hashes(for: "Hello, world!").isEmpty)
        }

        @Test
        func `empty String`() {
            #expect(hashes(for: "").isEmpty)
        }

        @Test
        func `single Quote`() {
            #expect(hashes(for: #"She said "hi""#).isEmpty)
        }

        @Test
        func `two Consecutive Quotes`() {
            #expect(hashes(for: #"value=""#).isEmpty)
        }

        @Test
        func `triple Quotes Need One Hash`() {
            #expect(hashes(for: #"content with """ in it"#) == "#")
        }

        @Test
        func `triple Quotes Followed By One Hash`() {
            #expect(hashes(for: ##"content with """# in it"##) == "##")
        }

        @Test
        func `triple Quotes Followed By Two Hashes`() {
            #expect(hashes(for: ###"content with """## in it"###) == "###")
        }

        @Test
        func `backslash Needs One Hash`() {
            #expect(hashes(for: #"path\to\file"#) == "#")
        }

        @Test
        func `backslash Paren Needs One Hash`() {
            #expect(hashes(for: #"value is \(x)"#) == "#")
        }

        @Test
        func `backslash Hash Paren Needs Two Hashes`() {
            #expect(hashes(for: ##"value is \#(x)"##) == "##")
        }

        @Test
        func `backslash Double Hash Paren Needs Three Hashes`() {
            #expect(hashes(for: ###"value is \##(x)"###) == "###")
        }

        @Test
        func `backslash Hash Alone Needs Two Hashes`() {
            #expect(hashes(for: ##"contains \# sequence"##) == "##")
        }

        @Test
        func `backslash Hash N Newline Needs Two Hashes`() {
            #expect(hashes(for: ##"contains \#n newline"##) == "##")
        }

        @Test
        func `backslash Double Hash N Newline Needs Three Hashes`() {
            #expect(hashes(for: ###"contains \##n newline"###) == "###")
        }

        @Test
        func `triple Quote And Backslash Hash Take Maximum`() {
            let content = ##"has """ and \#(x)"##
            #expect(hashes(for: content) == "##")
        }

        @Test
        func `triple Quote Hash And Backslash Take Maximum`() {
            let content = ##"has """# and \"##
            #expect(hashes(for: content) == "##")
        }

        @Test
        func `a quote or backslash under a combining character counts`() {
            #expect(hashes(for: "\\\u{301}") == "#")
            #expect(hashes(for: "\"\"\"\u{301}") == "#")
            #expect(hashes(for: "\\#\u{301}") == "##")
        }

        @Test
        func `write puts the hashes after the closing quotes and keeps the indentation of a call after await`() throws {
            try File.Directory.temporary { dir in
                let path = dir.path / "Sample.swift"
                try File(path).write.atomic(
                    """
                    func sample() async {
                        await snapshot(as: .lines) {
                            value
                        }
                    }

                    """
                )
                try Test::Test.Snapshot.Inline.Rewriter.write(from: [
                    path: [
                        .init(
                            expected: nil,
                            actual: #"a "b\n" c"#,
                            wasRecording: true,
                            filePath: path,
                            function: "sample()",
                            line: 2,
                            column: 11
                        )
                    ]
                ])
                let written = try File(path).read.full { span in
                    span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
                }
                #expect(
                    written == ##"""
                        func sample() async {
                            await snapshot(as: .lines) {
                                value
                            } matches: {
                                #"""
                                a "b\n" c
                                """#
                            }
                        }

                        """##
                )
            }
        }

        @Test
        func `write replaces the closure of each call, in the order of their lines`() throws {
            try File.Directory.temporary { dir in
                let path = dir.path / "Sample.swift"
                try File(path).write.atomic(
                    """
                    func sample() {
                        snapshot(as: .lines) {
                            one
                        } matches: {
                            "old"
                        }
                        snapshot(as: .lines) {
                            two
                        }
                    }

                    """
                )
                func entry(_ actual: Swift.String, line: Text.Line.Number) -> Test::Test.Snapshot.Inline.State.Entry {
                    .init(expected: nil, actual: actual, wasRecording: true, filePath: path, function: "sample()", line: line, column: 5)
                }
                try Test::Test.Snapshot.Inline.Rewriter.write(from: [path: [entry("second", line: 7), entry("first", line: 2)]])
                let written = try File(path).read.full { span in
                    span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
                }

                #expect(!written.contains("\"old\""))
                #expect(written.firstRange(of: "first")!.lowerBound < written.firstRange(of: "second")!.lowerBound)
            }
        }
    }

    extension `Test.Snapshot.Inline.Rewriter Tests` {
        private func rewritten(_ source: Swift.String, _ entries: [(line: Text.Line.Number, actual: Swift.String)]) throws -> Swift.String {
            try File.Directory.temporary { dir in
                let path = dir.path / "Sample.swift"
                try File(path).write.atomic(source)
                try Test::Test.Snapshot.Inline.Rewriter.write(from: [
                    path: entries.map {
                        .init(expected: nil, actual: $0.actual, wasRecording: true, filePath: path, function: "sample()", line: $0.line, column: 1)
                    }
                ])
                return try File(path).read.full { span in
                    span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
                }
            }
        }

        @Test
        func `only the snapshot call on the line of an entry changes`() throws {
            let source = """
                prepare()
                snapshot(as: .lines) { one }
                print(snapshot(as: .lines) { two })
                snapshot(as: .lines) { three }

                """
            #expect(try rewritten(source, []) == source)
            #expect(try rewritten(source, [(9, "x")]) == source)
            #expect(
                try rewritten(source, [(3, "2")]) == """
                    prepare()
                    snapshot(as: .lines) { one }
                    print(snapshot(as: .lines) { two } matches: {
                        \"""
                        2
                        \"""
                    })
                    snapshot(as: .lines) { three }

                    """
            )
        }

        @Test
        func `an empty value and an empty line are written without trailing spaces`() throws {
            #expect(
                try rewritten("snapshot(as: .lines) { a }\nsnapshot(as: .lines) { b }\n", [(1, ""), (2, "x\n\ny")]) == """
                    snapshot(as: .lines) { a } matches: {
                        \"""
                        \"""
                    }
                    snapshot(as: .lines) { b } matches: {
                        \"""
                        x

                        y
                        \"""
                    }

                    """
            )
        }

        @Test
        func `a call without a trailing closure gets its closure between the parentheses`() throws {
            #expect(
                try rewritten(
                    """
                    snapshot(as: .lines, { a })
                    snapshot(as: .lines, { b }, matches: { "old" })
                    snapshot(as: .lines, { c }, matches: { "old" }, filePath: path, line: 3)
                    snapshot(as: .lines, { d }, line: 4)

                    """,
                    [(1, "1"), (2, "2"), (3, "3"), (4, "4")]
                ) == """
                    snapshot(as: .lines, { a }, matches: {
                        \"""
                        1
                        \"""
                    })
                    snapshot(as: .lines, { b }, matches: {
                        \"""
                        2
                        \"""
                    })
                    snapshot(as: .lines, { c }, matches: {
                        \"""
                        3
                        \"""
                    }, filePath: path, line: 3)
                    snapshot(as: .lines, { d }, matches: {
                        \"""
                        4
                        \"""
                    }, line: 4)

                    """
            )
        }

        @Test
        func `a call over several lines keeps its lines`() throws {
            #expect(
                try rewritten(
                    """
                    snapshot(
                        as: .lines,
                        { a },
                        matches: { "old" },
                        line: 3
                    )

                    """,
                    [(1, "1")]
                ) == """
                    snapshot(
                        as: .lines,
                        { a },
                        matches: {
                        \"""
                        1
                        \"""
                    },
                        line: 3
                    )

                    """
            )
        }

        #if os(Linux)
            @Test
            func `a source that cannot be written is an error that names it`() {
                do throws(Test::Test.Snapshot.Inline.Rewriter.Error) {
                    try Test::Test.Snapshot.Inline.Rewriter.write(from: ["/proc/version": []])
                    Issue.record("a file under /proc cannot be replaced")
                } catch {
                    guard case .writeFailed(let path, _) = error else {
                        Issue.record("\(error)")
                        return
                    }
                    #expect(path == "/proc/version")
                }
            }
        #endif
    }
#endif
