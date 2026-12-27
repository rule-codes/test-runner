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
#endif
