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
