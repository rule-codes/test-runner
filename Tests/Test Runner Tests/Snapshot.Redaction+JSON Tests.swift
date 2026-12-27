import Test_Runner_Test_Support
import Testing

@Suite
struct `Snapshot.Redaction+JSON Tests` {
    @Suite struct Unit {}
}

extension `Snapshot.Redaction+JSON Tests`.Unit {

    @Test func `json path replaces simple key`() {
        let redaction = Snapshot.Redaction<Swift.String>.json(
            path: "id",
            replacement: "[id]"
        )
        let input = #"{"id":"abc-123","name":"Alice"}"#
        let output = redaction.apply(input)
        #expect(output.contains("\"[id]\""))
        #expect(!output.contains("abc-123"))
    }

    @Test func `json path replaces nested key`() {
        let redaction = Snapshot.Redaction<Swift.String>.json(
            path: "user.id",
            replacement: "[uuid]"
        )
        let input = #"{"user":{"id":"abc","name":"Alice"}}"#
        let output = redaction.apply(input)
        #expect(output.contains("\"[uuid]\""))
        #expect(!output.contains("abc"))
    }

    @Test func `json path replaces array element`() {
        let redaction = Snapshot.Redaction<Swift.String>.json(
            path: "items.0",
            replacement: "[first]"
        )
        let input = #"{"items":["apple","banana"]}"#
        let output = redaction.apply(input)
        #expect(output.contains("\"[first]\""))
        #expect(!output.contains("apple"))
        #expect(output.contains("banana"))
    }

    @Test func `json glob replaces recursive descent`() {
        let redaction = Snapshot.Redaction<Swift.String>.json(
            glob: "**.created_at",
            replacement: "[timestamp]"
        )
        let input = #"{"user":{"created_at":"2024-01-01"},"post":{"created_at":"2024-06-15"}}"#
        let output = redaction.apply(input)
        #expect(!output.contains("2024-01-01"))
        #expect(!output.contains("2024-06-15"))
        #expect(output.contains("\"[timestamp]\""))
    }

    @Test func `json glob replaces single level wildcard`() {
        let redaction = Snapshot.Redaction<Swift.String>.json(
            glob: "meta.*",
            replacement: "[redacted]"
        )
        let input = #"{"meta":{"a":"1","b":"2"},"data":"keep"}"#
        let output = redaction.apply(input)
        #expect(output.contains("\"[redacted]\""))
        #expect(output.contains("keep"))
    }

    @Test func `json dynamic replacement receives current value`() {
        let redaction = Snapshot.Redaction<Swift.String>.json(
            path: "count"
        ) { value in
            "[was:\(value)]"
        }
        let input = #"{"count":42}"#
        let output = redaction.apply(input)
        #expect(output.contains("[was:42]"))
    }

    @Test func `json path on missing key returns unchanged`() {
        let redaction = Snapshot.Redaction<Swift.String>.json(
            path: "nonexistent.key",
            replacement: "[replaced]"
        )
        let input = #"{"name":"Alice"}"#
        let output = redaction.apply(input)
        #expect(output.contains("Alice"))
        #expect(!output.contains("[replaced]"))
    }

    @Test func `json redaction on invalid JSON returns input unchanged`() {
        let redaction = Snapshot.Redaction<Swift.String>.json(
            path: "id",
            replacement: "[id]"
        )
        let input = "not valid json {"
        let output = redaction.apply(input)
        #expect(output == input)
    }
}

extension `Snapshot.Redaction+JSON Tests`.Unit {
    @Test(arguments: [
        ("a", #"{"a":"X","b":[1,{"c":true}]}"#),
        ("b", #"{"a":null,"b":"X"}"#),
        ("b.0", #"{"a":null,"b":["X",{"c":true}]}"#),
        ("b.1", #"{"a":null,"b":[1,"X"]}"#),
        ("b.1.c", #"{"a":null,"b":[1,{"c":"X"}]}"#),
        ("b.2", #"{"a":null,"b":[1,{"c":true}]}"#),
        ("b.-1", #"{"a":null,"b":[1,{"c":true}]}"#),
        ("b.first", #"{"a":null,"b":[1,{"c":true}]}"#),
        ("a.c", #"{"a":null,"b":[1,{"c":true}]}"#),
        ("", #""X""#),
    ])
    func `a path and the same glob replace one value and leave the rest`(path: Swift.String, expected: Swift.String) {
        let input = #"{"b":[1,{"c":true}],"a":null}"#

        #expect(Self.compact(Snapshot.Redaction<Swift.String>.json(path: path, replacement: "X").apply(input)) == expected)
        #expect(Self.compact(Snapshot.Redaction<Swift.String>.json(glob: path, replacement: "X").apply(input)) == expected)
    }

    @Test(arguments: [
        ("*", #"{"a":"X","b":"X"}"#),
        ("*.*", #"{"a":null,"b":["X","X"]}"#),
        ("b.*", #"{"a":null,"b":["X","X"]}"#),
        ("*.*.c", #"{"a":null,"b":[1,{"c":"X"}]}"#),
        ("**.c", #"{"a":null,"b":[1,{"c":"X"}]}"#),
        ("**", #""X""#),
        ("a.*", #"{"a":null,"b":[1,{"c":true}]}"#),
    ])
    func `a glob replaces every value it matches`(glob: Swift.String, expected: Swift.String) {
        let redaction = Snapshot.Redaction<Swift.String>.json(glob: glob, replacement: "X")

        #expect(Self.compact(redaction.apply(#"{"b":[1,{"c":true}],"a":null}"#)) == expected)
        #expect(redaction.apply("{") == "{")
    }

    @Test(arguments: [
        ("text", "word"), ("number", "1.5"), ("flag", "true"), ("nothing", "null"), ("list", "[1]"),
    ])
    func `a replacement by function gets the text of any value`(key: Swift.String, text: Swift.String) {
        let redaction = Snapshot.Redaction<Swift.String>.json(path: key) { "<\($0)>" }
        let output = redaction.apply(#"{"text":"word","number":1.5,"flag":true,"nothing":null,"list":[1]}"#)

        #expect(output.contains("\"\(key)\": \"<\(text)>\""))
        #expect(redaction.apply("{") == "{")
    }

    private static func compact(_ text: Swift.String) -> Swift.String {
        text.filter { !$0.isWhitespace }
    }
}
