import Standard_Library_Extensions_Test_Support
import Test_Runner_Test_Support
import Testing

@Suite
struct `Snapshot.Comparison+JSON Tests` {
    @Suite struct Unit {}
    @Suite struct Integration {}
}

extension `Snapshot.Comparison+JSON Tests`.Unit {

    @Test func `identical JSON returns nil diff`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            #"{"name":"Alice","age":30}"#,
            #"{"name":"Alice","age":30}"#
        )
        #expect(result == nil)
    }

    @Test func `added key produces structural change`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            #"{"name":"Alice"}"#,
            #"{"name":"Alice","email":"a@b.com"}"#
        )
        #expect(result != nil)
        let ops = result!.changes
        #expect(!ops.isEmpty)
        let added = ops.filter {
            if case .added = $0 { return true }
            return false
        }
        #expect(added.count == 1)
        if case .added(let path, let value) = added.first {
            #expect(path == ["email"])
            #expect(value == #""a@b.com""#)
        }
    }

    @Test func `removed key produces structural change`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            #"{"name":"Alice","age":30}"#,
            #"{"name":"Alice"}"#
        )
        #expect(result != nil)
        let ops = result!.changes
        let removed = ops.filter {
            if case .removed = $0 { return true }
            return false
        }
        #expect(removed.count == 1)
        if case .removed(let path, let value) = removed.first {
            #expect(path == ["age"])
            #expect(value == "30")
        }
    }

    @Test func `modified value produces structural change`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            #"{"name":"Alice"}"#,
            #"{"name":"Bob"}"#
        )
        #expect(result != nil)
        let ops = result!.changes
        #expect(ops.count == 1)
        if case .modified(let path, let old, let new) = ops.first {
            #expect(path == ["name"])
            #expect(old == #""Alice""#)
            #expect(new == #""Bob""#)
        }
    }

    @Test func `nested change produces correct path`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            #"{"user":{"name":"Alice"}}"#,
            #"{"user":{"name":"Bob"}}"#
        )
        #expect(result != nil)
        let ops = result!.changes
        #expect(ops.count == 1)
        if case .modified(let path, _, _) = ops.first {
            #expect(path == ["user", "name"])
        }
    }

    @Test func `array element change uses index notation`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            #"{"items":["apple","banana"]}"#,
            #"{"items":["apple","cherry"]}"#
        )
        #expect(result != nil)
        let ops = result!.changes
        let modified = ops.filter {
            if case .modified = $0 { return true }
            return false
        }
        #expect(modified.count >= 1)
        if case .modified(let path, _, _) = modified.first {
            #expect(path == ["items", "1"])
        }
        #expect(result!.summary.contains("items[1]"))
    }

    @Test func `duplicate object member names fall back to line diff`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            #"{"name":"Alice","name":"Alicia"}"#,
            #"{"name":"Bob","name":"Bobby"}"#
        )
        #expect(result != nil)
        #expect(result?.changes.isEmpty == true)
        #expect(!result!.summary.isEmpty)
    }

    @Test func `invalid JSON falls back to line diff`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            "not json\nline 2",
            "not json\nline 3"
        )
        #expect(result != nil)
        #expect(result?.changes.isEmpty == true)
        #expect(!result!.summary.isEmpty)
    }

    @Test func `summary format shows count and operations`() {
        let comparison = Snapshot.Comparison<Swift.String>.json
        let result = comparison.difference(
            #"{"a":1,"b":2}"#,
            #"{"a":1,"b":3,"c":4}"#
        )
        #expect(result != nil)
        #expect(result!.summary.contains("structural change"))
        #expect(result!.summary.contains("~") || result!.summary.contains("+"))
    }
}

extension `Snapshot.Comparison+JSON Tests`.Integration {

    @Test func `structural strategy has json suffix`() {
        let strategy = Snapshot.Strategy<Test::Test.Benchmark.Measurement, Swift.String>
            .structural
        #expect(strategy.suffix == "json")
    }

    @Test(.hang) func `structural strategy captures JSON string`() async throws {
        let strategy = Snapshot.Strategy<Test::Test.Benchmark.Measurement, Swift.String>
            .structural
        let captured = try await strategy.capture(Test::Test.Benchmark.Measurement(durations: [.milliseconds(500)]))
        #expect(captured.contains("durations_seconds"))
    }

    @Test func `structural representation encodes to bytes and back`() {
        let strategy = Snapshot.Strategy<Test::Test.Benchmark.Measurement, Swift.String>
            .structural
        let original = #"{"key":"value"}"#
        let bytes = strategy.representation.encode(original)
        let roundtripped = strategy.representation.decode(bytes)
        #expect(roundtripped == original)
    }
}

extension `Snapshot.Comparison+JSON Tests`.Unit {
    @Test func `the summary names every change by its path`() throws {
        let difference = try #require(
            Snapshot.Comparison<Swift.String>.json.difference(
                #"{"a":{"b":[true,null]},"gone":"x"}"#,
                #"{"a":{"b":[false,null,{"new":2}]}}"#
            )
        )

        #expect(difference.summary.hasPrefix("3 structural changes:\n"))
        #expect(
            difference.summary.split(separator: "\n").dropFirst().sorted() == [
                "+ a.b[2].new: 2", "- gone: \"x\"", "~ a.b[0]: true → false",
            ]
        )
    }

    @Test(arguments: [
        ("1", "null", "1 structural change:\n~ (root): 1 → null"),
        ("{}", "[]", "1 structural change:\n~ (root): {...} → [...]"),
    ])
    func `a change of the whole document is named the root`(old: Swift.String, new: Swift.String, summary: Swift.String) {
        #expect(Snapshot.Comparison<Swift.String>.json.difference(old, new)?.summary == summary)
    }

    @Test func `documents of which one is no JSON are compared by lines`() {
        #expect(Snapshot.Comparison<Swift.String>.json.difference("{}", "{")?.changes.isEmpty == true)
        #expect(Snapshot.Comparison<Swift.String>.json.difference("{", "{") == nil)
    }
}

extension `Snapshot.Comparison+JSON Tests`.Unit {
    @Test func `an object that is gone is named by its values`() {
        let difference = Snapshot.Comparison<Swift.String>.json.difference(#"{"a":{"b":1}}"#, "{}")

        #expect(difference?.summary == "1 structural change:\n- a.b: 1")
    }
}
