import File_System
import JSON
import Test_Runner_Test_Support
import Testing
import Time

@testable import Test_Runner

enum `Test.Reporter.JSON Tests` {}

extension `Test.Reporter.JSON Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
    }
}

extension `Test.Reporter.JSON Tests`.Test.Unit {

    @Test
    func `a test name with quotes and a backslash serializes to valid JSON`() throws {
        let event = Test::Test.Event(
            id: .stub(#"says "hi" \ bye"#),
            kind: .test.ended,
            result: .passed
        )
        let text = Test::Test.Reporter.Record.text(for: event)

        #expect(try JSON.parse(text)["test_id"] == event.id.map { JSON.string($0.fullyQualifiedName) })
        #expect(text.contains(#"says \"hi\" \\ bye"#))
    }

    @Test
    func `elapsed nanoseconds include whole seconds`() {
        let event = Test::Test.Event(kind: .run.ended, elapsed: .milliseconds(2500))
        let record = Test::Test.Reporter.Record.text(for: event)

        #expect(record.contains(#""elapsed_ns":2500000000"#))
    }

    @Test
    func `an event's wall-clock and monotonic times are written`() throws {
        let wall = try Time::Time.Instant(secondsSinceUnixEpoch: 1_700_000_000, nanosecondFraction: 5)
        let event = Test::Test.Event(kind: .run.started, wall: wall, monotonic: .milliseconds(1500))
        let text = Test::Test.Reporter.Record.text(for: event)

        #expect(text.contains(#""wall_seconds":1700000000"#))
        #expect(text.contains(#""wall_nanoseconds":5"#))
        #expect(text.contains(#""monotonic_ns":1500000000"#))
    }

    @Test
    func `an event without times writes none`() {
        let text = Test::Test.Reporter.Record.text(for: Test::Test.Event(kind: .run.started))

        #expect(!text.contains("wall_"))
        #expect(!text.contains("monotonic_ns"))
    }
}

extension `Test.Reporter.JSON Tests`.Test.Unit {

    @Test(.timeLimit(.minutes(1)))
    func `the JSON reporter writes each event before the run finishes`() async throws {
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.json"
            let sink = Test::Test.Reporter.json(to: path).sink()

            let first = Test::Test.Event(id: .stub("first"), kind: .test.ended, result: .passed)
            let second = Test::Test.Event(id: .stub("second"), kind: .test.ended, result: .failed)

            await sink.send(first)
            #expect(try Self.text(at: path).contains("first"))

            await sink.send(second)
            #expect(try Self.text(at: path).contains("second"))

            await sink.finish()
            let expected = try JSON.object([
                (
                    "events",
                    .array([
                        JSON.parse(Test::Test.Reporter.Record.text(for: first)),
                        JSON.parse(Test::Test.Reporter.Record.text(for: second)),
                    ])
                )
            ])
            #expect(try JSON.parse(try Self.text(at: path)) == expected)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `the JSON reporter writes an empty events array when nothing was sent`() async throws {
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.json"
            let sink = Test::Test.Reporter.json(to: path).sink()
            await sink.finish()

            #expect(try Self.text(at: path) == "{\"events\":[]}\n")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `the structured reporter writes each record before the run finishes`() async throws {
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.jsonl"
            let sink = Test::Test.Reporter.structured(to: path).sink()

            await sink.send(Test::Test.Event(kind: .run.started))
            await sink.send(Test::Test.Event(id: .stub("first"), kind: .test.started))

            let lines = try Self.text(at: path).split(separator: "\n")
            #expect(lines.count == 2)
            #expect(lines.last?.contains("testStarted") == true)

            await sink.finish()
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `an attachment is written to its own file named after its event and the record refers to it`() async throws {
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.jsonl"
            let sink = Test::Test.Reporter.structured(to: path).sink()
            let event = Test::Test.Event(
                kind: .attachmentRecorded,
                attachment: Test::Test.Attachment(name: "diff.txt", string: "hello")
            )

            await sink.send(event)

            let file = "\(event.identifier.description).txt"
            #expect(try Self.text(at: dir.path / File.Path.Component(unchecked: file)) == "hello")
            #expect(try Self.text(at: path).contains(file))

            await sink.finish()
        }
    }

    static func text(at path: File.Path) throws -> Swift.String {
        try File(path).read.full { span in
            span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
        }
    }
}

extension `Test.Reporter.JSON Tests`.Test.Unit {
    static let id = Test::Test.Event.Identifier(high: 1, low: 2)
    static let parent = Test::Test.Event.Identifier(high: 0, low: 0)
    static let head = #""id":"00000000-0000-0001-0000-000000000002","parent_id":"#

    @Test(
        arguments: [
            (.nanoseconds(Int64.max), "9223372036854775807"), (.nanoseconds(-1), "-1"), (.seconds(Int64.max), nil), (.seconds(Int64.min), nil),
        ] as [(Swift.Duration, Swift.String?)]
    )
    func `a time that has no whole number of nanoseconds in an integer is left out`(duration: Swift.Duration, nanoseconds: Swift.String?) {
        let event = Test::Test.Event(identifier: Self.id, kind: .run.ended, monotonic: duration, elapsed: duration)
        let times = nanoseconds.map { #","monotonic_ns":\#($0),"elapsed_ns":\#($0)"# } ?? ""

        #expect(Test::Test.Reporter.Record.text(for: event) == #"{\#(Self.head)null,"kind":"runEnded"\#(times)}"#)
    }

    @Test
    func `the JSON reporter writes every field of an event`() throws {
        let event = Test::Test.Event(
            id: .stub("t"),
            identifier: Self.id,
            parent: Self.parent,
            kind: .attachmentRecorded,
            wall: try .init(secondsSinceUnixEpoch: 7, nanosecondFraction: 5),
            monotonic: .nanoseconds(3),
            elapsed: .nanoseconds(4),
            result: .skipped,
            attachment: .init(name: "a.txt", string: "x")
        )

        #expect(
            Test::Test.Reporter.Record.text(for: event, attachmentFile: File.Path.Component(unchecked: "f.txt"))
                == #"{\#(Self.head)"00000000-0000-0000-0000-000000000000","kind":"attachmentRecorded","test_id":"TestModule.t","result":"skipped","#
                + #""wall_seconds":7,"wall_nanoseconds":5,"monotonic_ns":3,"elapsed_ns":4,"#
                + #""attachment_name":"a.txt","attachment_type":"text/plain","attachment_file":"f.txt"}"#
        )
    }

    @Test(.timeLimit(.minutes(1)))
    func `the structured reporter writes the exact record of each event and leaves out an event without its content`() async throws {
        let location = Source.Location(fileID: "M/F.swift", line: 12, column: Text.Line.Column(_unchecked: Cardinal(UInt.max)))
        let expression = Test::Test.Expression(id: 1, code: "a", sourceLocation: location)
        let failure = Test::Test.Expectation.Failure(
            message: "m",
            expected: .init(string: "1", typeDescription: "Int"),
            actual: .init(string: "2", typeDescription: "Int")
        )
        func event(
            _ kind: Test::Test.Event.Kind,
            expectation: Test::Test.Expectation? = nil,
            issue: Test::Test.Issue? = nil,
            payload: Swift.String? = nil
        ) -> Test::Test.Event {
            .init(
                id: .stub("t"),
                identifier: Self.id,
                kind: kind,
                monotonic: .nanoseconds(3),
                elapsed: .milliseconds(1500),
                result: .passed,
                reason: "off",
                expectation: expectation,
                issue: issue,
                payload: payload
            )
        }
        let events = [
            event(.run.started), event(.test.started), event(.test.ended), event(.test.skipped), event(.run.ended),
            event(.attachmentRecorded), event(.expectationChecked), event(.issueRecorded), event(.plan),
            event(.expectationChecked, expectation: .init(id: 1, expression: expression)),
            event(.expectationChecked, expectation: .init(id: 1, expression: expression, failure: failure)),
            event(.issueRecorded, issue: .init(kind: .system("s"), sourceLocation: location)),
            event(.issueRecorded, issue: .init(kind: .system("s"))),
            event(.plan, payload: #"{"n":1}"#), event(.plan, payload: "no JSON"), event(.plan, payload: "null"),
        ]
        let place = #"{"fileID":"M/F.swift","line":12,"column":18446744073709551615}"#
        let expected = [
            #""runStarted","monotonic_ns":3"#,
            #""testStarted","monotonic_ns":3,"payload":{"test_id":"TestModule.t"}"#,
            #""testEnded","monotonic_ns":3,"payload":{"test_id":"TestModule.t","result":"passed","elapsed_seconds":1.5}"#,
            #""testSkipped","monotonic_ns":3,"payload":{"test_id":"TestModule.t","reason":"off"}"#,
            #""runEnded","monotonic_ns":3,"payload":{"elapsed_seconds":1.5}"#,
            #""expectationFailed","monotonic_ns":3,"payload":{"test_id":"TestModule.t","expression":"a","source_location":\#(place),"message":"m","expected":"1","actual":"2"}"#,
            #""issueRecorded","monotonic_ns":3,"payload":{"test_id":"TestModule.t","issue_kind":"System error: s","source_location":\#(place)}"#,
            #""issueRecorded","monotonic_ns":3,"payload":{"test_id":"TestModule.t","issue_kind":"System error: s"}"#,
            #""planRecord","monotonic_ns":3,"payload":{"n":1}"#,
            #""planRecord","monotonic_ns":3,"payload":"no JSON""#,
            #""planRecord","monotonic_ns":3"#,
        ]

        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.jsonl"
            let sink = Test::Test.Reporter.structured(to: path).sink()
            for event in events { await sink.send(event) }
            await sink.finish()

            let written = try Self.text(at: path)
            #expect(written.last == "\n")
            #expect(written.split(separator: "\n").map(Swift.String.init) == expected.map { #"{"version":1,\#(Self.head)null,"kind":\#($0)}"# })
        }
    }

    @Test(
        .timeLimit(.minutes(1)),
        arguments: [
            ("a.txt", ".txt"), ("a.tar.gz", ".gz"), ("a", ""), (".hidden", ""), ("a.", ""), ("a.b/c", ""),
        ]
    )
    func `the file of an attachment keeps an extension that is one`(name: Swift.String, suffix: Swift.String) async throws {
        try await File.Directory.temporary { dir async throws in
            let sink = Test::Test.Reporter.json(to: dir.path / "report.json").sink()
            await sink.send(.init(identifier: Self.id, kind: .attachmentRecorded, attachment: .init(name: name, string: "x")))
            await sink.finish()

            let file = Self.id.description + suffix
            #expect(try Self.text(at: dir.path / File.Path.Component(unchecked: file)) == "x")
            #expect(try Self.text(at: dir.path / "report.json").contains(#""attachment_file":"\#(file)""#))
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `an attachment whose extension no file can have still gets a file`() async throws {
        try await File.Directory.temporary { dir async throws in
            let sink = Test::Test.Reporter.json(to: dir.path / "report.json").sink()
            await sink.send(.init(identifier: Self.id, kind: .attachmentRecorded, attachment: .init(name: "a.\u{0}\n", string: "x")))
            await sink.finish()

            #expect(try Self.text(at: dir.path / File.Path.Component(unchecked: "%\(Self.id)%2E%00%0A")) == "x")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a reporter that cannot write says so once, and one without a file prints`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            try await File.Directory.temporary { dir async throws in
                let file = dir.path / "file"
                try File(file).write.atomic("x")
                let blocked = Test::Test.Reporter.json(to: file / "report.json").sink()
                await blocked.send(.init(identifier: Self.id, kind: .attachmentRecorded, attachment: .init(name: "a", string: "x")))
                await blocked.finish()
            }
            let printing = Test::Test.Reporter.json().sink()
            await printing.send(.init(identifier: Self.id, kind: .attachmentRecorded, attachment: .init(name: "a", string: "x")))
            await printing.finish()
        }
        let output = Swift.String(printed: try #require(exit).standardOutputContent)
        let record = #"{\#(Self.head)null,"kind":"attachmentRecorded","attachment_name":"a","attachment_type":"text/plain"}"#

        #expect(output.split(separator: "warning: the test reporter could not write to ", omittingEmptySubsequences: false).count == 2)
        #expect(output.hasSuffix("{\"events\":[\n\(record)\n]}\n"))
    }

    @Test(.timeLimit(.minutes(1)))
    func `a file that can no longer be written is warned about`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            try await File.Directory.temporary { dir async throws in
                let path = dir.path / "report.jsonl"
                let sink = Test::Test.Reporter.structured(to: path).sink()
                await sink.send(.init(kind: .run.started))
                try File(path).delete()
                try File.Directory(path).create.recursive()
                await sink.send(.init(kind: .run.ended))
                await sink.finish()
            }
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)

        #expect(output.contains("warning: the test reporter could not write to "))
    }
}

extension `Test.Reporter.JSON Tests`.Test.Unit {
    @Test(.timeLimit(.minutes(1)))
    func `a report takes the place of an older one`() async throws {
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.json"
            try File(path).write.atomic("an older and longer report")
            let sink = Test::Test.Reporter.json(to: path).sink()
            await sink.finish()

            #expect(try Self.text(at: path) == "{\"events\":[]}\n")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a report that cannot be begun is warned about by its path`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            try await File.Directory.temporary { dir async throws in
                let file = dir.path / "file"
                try File(file).write.atomic("x")
                let sink = Test::Test.Reporter.structured(to: file / "report.jsonl").sink()
                await sink.send(.init(kind: .run.started))
                await sink.finish()
            }
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)
        let blocked: File.Path = "file"

        #expect(output.contains("warning: the test reporter could not write to "))
        #expect(output.contains("\(blocked / "report.jsonl"): "))
    }

    @Test(.timeLimit(.minutes(1)))
    func `an attachment that cannot be written is warned about by its path and leaves the report whole`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            try await File.Directory.temporary { dir async throws in
                let path = dir.path / "report.json"
                try File.Directory(dir.path / File.Path.Component(unchecked: Self.id.description)).create.recursive()
                let sink = Test::Test.Reporter.json(to: path).sink()
                await sink.send(.init(identifier: Self.id, kind: .attachmentRecorded, attachment: .init(name: "a", string: "x")))
                await sink.finish()

                let report = try Self.text(at: path)
                precondition(report.hasSuffix(",\"attachment_type\":\"text/plain\"}\n]}\n"), report)
            }
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)

        #expect(output.contains("warning: the test reporter could not write to "))
        #expect(output.contains("\(Self.id): "))
    }
}
