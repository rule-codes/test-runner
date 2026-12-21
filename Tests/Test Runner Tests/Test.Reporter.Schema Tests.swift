import File_System
import JSON
import JSON_Schema
import Test_Runner_Test_Support
import Testing
import Time

@testable import Test_Runner

enum `Test.Reporter.Schema Tests` {}

extension `Test.Reporter.Schema Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
    }
}

extension `Test.Reporter.Schema Tests`.Test.Unit {

    @Test(.timeLimit(.minutes(1)))
    func `the document of the JSON reporter keeps to its schema`() async throws {
        let schema = try Self.schema("test-report")
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.json"
            let sink = Test::Test.Reporter.json(to: path).sink()
            for event in try Self.events() { await sink.send(event) }
            await sink.finish()

            let document = try JSON.parse(try Self.text(at: path))
            #expect(try schema.validate(document.value).isEmpty)
            #expect(document.object?.first?.value.array?.count == 8)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a document without events keeps to its schema`() async throws {
        let schema = try Self.schema("test-report")
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.json"
            let sink = Test::Test.Reporter.json(to: path).sink()
            await sink.finish()

            #expect(try schema.validate(JSON.parse(try Self.text(at: path)).value).isEmpty)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `each record of the structured reporter keeps to its schema`() async throws {
        let schema = try Self.schema("test-structured")
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.jsonl"
            let sink = Test::Test.Reporter.structured(to: path).sink()
            for event in try Self.events() { await sink.send(event) }
            await sink.finish()

            let lines = try Self.text(at: path).split(separator: "\n")
            #expect(lines.count == 8)
            for line in lines {
                let record = try JSON.parse(Swift.String(line))
                #expect(try schema.validate(record.value).isEmpty)
            }
        }
    }

    @Test
    func `a field that changes breaks the document schema`() throws {
        let schema = try Self.schema("test-report")
        let text = #"{"events":[{"id":"not-an-identifier","parent_id":null,"kind":"runStarted"}]}"#

        #expect(try !schema.validate(JSON.parse(text).value).isEmpty)
    }

    @Test
    func `a field that changes breaks the record schema`() throws {
        let schema = try Self.schema("test-structured")
        let identifier = "0b6f2c1e-8d3a-4c52-9f10-3a7d5e2b9c44"
        let text = #"{"version":1,"id":"\#(identifier)","parent_id":null,"kind":"testEnded","payload":{"result":"won"}}"#

        #expect(try !schema.validate(JSON.parse(text).value).isEmpty)
    }
}

extension `Test.Reporter.Schema Tests`.Test.Unit {

    static func events() throws -> [Test::Test.Event] {
        let wall = try Time::Time.Instant(secondsSinceUnixEpoch: 1_700_000_000, nanosecondFraction: 5)
        let run = Test::Test.Event(kind: .run.started, wall: wall, monotonic: .milliseconds(1500))
        let started = Test::Test.Event(
            id: .stub("first"),
            parent: run.identifier,
            kind: .test.started,
            wall: wall,
            monotonic: .milliseconds(1600)
        )
        let location = Source.Location(
            fileID: "Module/File.swift",
            line: Text.Line.Number(12),
            column: Text.Line.Column(_unchecked: Cardinal(UInt(3)))
        )
        let expression = Test::Test.Expression(id: 1, code: "a == b", sourceLocation: location)
        let failing = Test::Test.Expectation(
            id: 1,
            expression: expression,
            isPassing: false,
            failure: Test::Test.Expectation.Failure(
                message: "Expectation failed",
                expected: Test::Test.Expression.Value(string: "1", typeDescription: "Int"),
                actual: Test::Test.Expression.Value(string: "2", typeDescription: "Int")
            )
        )
        return [
            run,
            started,
            Test::Test.Event(id: .stub("first"), parent: started.identifier, kind: .expectationChecked, expectation: failing),
            Test::Test.Event(
                id: .stub("first"),
                parent: started.identifier,
                kind: .issueRecorded,
                issue: Test::Test.Issue(kind: .system("broken"), sourceLocation: location)
            ),
            Test::Test.Event(
                id: .stub("first"),
                parent: started.identifier,
                kind: .attachmentRecorded,
                attachment: Test::Test.Attachment(name: "diff.txt", string: "hello")
            ),
            Test::Test.Event(
                id: .stub("first"),
                parent: started.identifier,
                kind: .test.ended,
                elapsed: .milliseconds(2500),
                result: .failed
            ),
            Test::Test.Event(id: .stub("second"), parent: run.identifier, kind: .test.skipped, reason: "disabled"),
            Test::Test.Event(kind: .run.ended, elapsed: .seconds(3)),
        ]
    }

    static func schema(_ name: Swift.String) throws -> JSON_Schema {
        let file = #filePath
        let root = file.split(separator: "/", omittingEmptySubsequences: false).dropLast(3)
        let path = File.Path(stringLiteral: root.joined(separator: "/") + "/Schemas/\(name).schema.json")
        return try JSON_Schema(JSON.parse(try text(at: path)).value)
    }

    static func text(at path: File.Path) throws -> Swift.String {
        try File(path).read.full { span in
            span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
        }
    }
}
