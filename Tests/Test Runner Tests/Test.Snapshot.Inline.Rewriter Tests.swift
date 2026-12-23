#if SwiftSyntax
    import File_System
    import File_System_Test_Support
    import Testing

    @testable import Test_Runner_Inline_Snapshot

    @Suite
    struct `Test.Snapshot.Inline.Rewriter Tests` {
        @Test
        func `plain Text`() {
            #expect(hashCount(for: "Hello, world!") == 0)
        }

        @Test
        func `empty String`() {
            #expect(hashCount(for: "") == 0)
        }

        @Test
        func `single Quote`() {
            #expect(hashCount(for: #"She said "hi""#) == 0)
        }

        @Test
        func `two Consecutive Quotes`() {
            #expect(hashCount(for: #"value=""#) == 0)
        }

        @Test
        func `triple Quotes Need One Hash`() {
            #expect(hashCount(for: #"content with """ in it"#) == 1)
        }

        @Test
        func `triple Quotes Followed By One Hash`() {
            #expect(hashCount(for: ##"content with """# in it"##) == 2)
        }

        @Test
        func `triple Quotes Followed By Two Hashes`() {
            #expect(hashCount(for: ###"content with """## in it"###) == 3)
        }

        @Test
        func `backslash Needs One Hash`() {
            #expect(hashCount(for: #"path\to\file"#) == 1)
        }

        @Test
        func `backslash Paren Needs One Hash`() {
            #expect(hashCount(for: #"value is \(x)"#) == 1)
        }

        @Test
        func `backslash Hash Paren Needs Two Hashes`() {
            #expect(hashCount(for: ##"value is \#(x)"##) == 2)
        }

        @Test
        func `backslash Double Hash Paren Needs Three Hashes`() {
            #expect(hashCount(for: ###"value is \##(x)"###) == 3)
        }

        @Test
        func `backslash Hash Alone Needs Two Hashes`() {
            #expect(hashCount(for: ##"contains \# sequence"##) == 2)
        }

        @Test
        func `backslash Hash N Newline Needs Two Hashes`() {
            #expect(hashCount(for: ##"contains \#n newline"##) == 2)
        }

        @Test
        func `backslash Double Hash N Newline Needs Three Hashes`() {
            #expect(hashCount(for: ###"contains \##n newline"###) == 3)
        }

        @Test
        func `triple Quote And Backslash Hash Take Maximum`() {
            let content = ##"has """ and \#(x)"##
            #expect(hashCount(for: content) == 2)
        }

        @Test
        func `triple Quote Hash And Backslash Take Maximum`() {
            let content = ##"has """# and \"##
            #expect(hashCount(for: content) == 2)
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
