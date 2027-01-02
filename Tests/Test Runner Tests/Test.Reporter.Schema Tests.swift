import File_System
import JSON
import JSON_Schema
import Standard_Library_Extensions_Test_Support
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

    @Test(.hang)
    func `the document of the JSON reporter keeps to its schema`() async throws {
        let schema = Self.document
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

    @Test(.hang)
    func `a document without events keeps to its schema`() async throws {
        let schema = Self.document
        try await File.Directory.temporary { dir async throws in
            let path = dir.path / "report.json"
            let sink = Test::Test.Reporter.json(to: path).sink()
            await sink.finish()

            #expect(try schema.validate(JSON.parse(try Self.text(at: path)).value).isEmpty)
        }
    }

    @Test(.hang)
    func `each record of the structured reporter keeps to its schema`() async throws {
        let schema = Self.record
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
        let schema = Self.document
        let text = #"{"events":[{"id":"not-an-identifier","parent_id":null,"kind":"runStarted","field":1}]}"#

        #expect(try !schema.validate(JSON.parse(text).value).isEmpty)
    }

    @Test
    func `a field that changes breaks the record schema`() throws {
        let schema = Self.record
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
            column: Text.Line.Column(3)
        )
        let expression = Test::Test.Expression(id: 1, code: "a == b", sourceLocation: location)
        let failing = Test::Test.Expectation(
            id: 1,
            expression: expression,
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

    static let document = object(
        [JSON_Schema::JSON_Schema.Member(name: "events", schema: .object(.init([.type(.one(.array)), .items(schema(of: Test::Test.Reporter.Record.coder.shape))])))],
        required: ["events"]
    )

    static let record = JSON_Schema::JSON_Schema.object(
        .init([
            .oneOf([
                kind("runStarted", payload: nil),
                kind("runEnded", payload: Test::Test.Reporter.Payload.run.shape),
                kind("testStarted", payload: Test::Test.Reporter.Payload.started.shape),
                kind("testEnded", payload: Test::Test.Reporter.Payload.ended.shape),
                kind("testSkipped", payload: Test::Test.Reporter.Payload.skipped.shape),
                kind("expectationFailed", payload: Test::Test.Reporter.Payload.expectation.shape),
                kind("issueRecorded", payload: Test::Test.Reporter.Payload.issue.shape),
                kind("attachmentRecorded", payload: Test::Test.Reporter.Payload.attachment.shape),
            ])
        ])
    )

    static func kind(_ name: Swift.String, payload: JSON.Shape?) -> JSON_Schema {
        guard case .object(let members) = Test::Test.Reporter.Envelope(JSON.coder).fields.shape else { return .boolean(false) }
        return object(
            members.compactMap { member in
                switch member.key {
                case "kind": .init(name: member.key, schema: .object(.init([.const(.string(name))])))
                case "payload": payload.map { .init(name: member.key, schema: schema(of: $0)) }
                default: .init(name: member.key, schema: schema(of: member.shape))
                }
            },
            required: members.filter(\.isRequired).map(\.key) + (payload == nil ? [] : ["payload"])
        )
    }

    static func object(_ members: [JSON_Schema::JSON_Schema.Member], required: [Swift.String]) -> JSON_Schema {
        .object(.init([.type(.one(.object)), .properties(members), .required(required), .additionalProperties(.boolean(false))]))
    }

    static func schema(of shape: JSON.Shape) -> JSON_Schema {
        switch shape {
        case .any: .boolean(true)
        case .string: .object(.init([.type(.one(.string))]))
        case .boolean: .object(.init([.type(.one(.boolean))]))
        case .integer: .object(.init([.type(.one(.integer))]))
        case .number: .object(.init([.type(.one(.number))]))
        case .array(let element): .object(.init([.type(.one(.array)), .items(schema(of: element))]))
        case .dictionary(let value): .object(.init([.type(.one(.object)), .additionalProperties(schema(of: value))]))
        case .optional(let wrapped): .object(.init([.anyOf([schema(of: wrapped), .object(.init([.type(.one(.null))]))])]))
        case .choice(let values): .object(.init([.enum(values.map { .string($0) })]))
        case .union(let shapes): .object(.init([.anyOf(shapes.map { schema(of: $0) })]))
        case .named(_, let named): schema(of: named)
        case .reference: .boolean(false)

        case .object(let members):
            object(
                members.map { .init(name: $0.key, schema: schema(of: $0.shape)) },
                required: members.filter(\.isRequired).map(\.key)
            )
        }
    }

    static func text(at path: File.Path) throws -> Swift.String {
        try File(path).read.full { span in
            span.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
        }
    }
}
