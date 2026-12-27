import Cardinal
import JSON
import Test_Runner_Test_Support
import Testing

extension Test::Test.Environment.`Environment Tests` {
    @Suite struct JSON {}
}

extension Test::Test.Environment.`Environment Tests`.JSON {
    @Test
    func `serialize and deserialize preserves all fields`() throws {
        let original = Test::Test.Environment.capture()

        let roundtripped = try Test::Test.Environment.coder.parse(try JSON.text(original))

        #expect(roundtripped.architecture == original.architecture)
        #expect(roundtripped.processors.physical == original.processors.physical)
        #expect(roundtripped.processors.logical == original.processors.logical)
        #expect(roundtripped.memoryBytes == original.memoryBytes)
        #expect(roundtripped.version.system == original.version.system)
        #expect(roundtripped.version.swift == original.version.swift)
        #expect(roundtripped.optimization.rawValue == original.optimization.rawValue)
        #expect(roundtripped.fingerprint == original.fingerprint)
    }

    @Test
    func `features roundtrip correctly`() throws {
        let original = Test::Test.Environment.capture()

        let roundtripped = try Test::Test.Environment.coder.parse(try JSON.text(original))

        #expect(
            roundtripped.features.nonisolatedNonsendingByDefault
                == original.features.nonisolatedNonsendingByDefault
        )
        #expect(
            roundtripped.features.strictMemorySafety
                == original.features.strictMemorySafety
        )
    }

    @Test
    func `missing required key throws error`() {
        #expect(throws: JSON.Error.self) {
            _ = try Test::Test.Environment.coder.parse(#"{"architecture":"arm64"}"#)
        }
    }
}

extension Test::Test.Environment.`Environment Tests`.JSON {
    @Test(arguments: ["physical_cores", "logical_cores", "memory_bytes"])
    func `a count below zero is refused when read`(field: Swift.String) throws {
        let text = try JSON.text(Self.environment())
        let negative = text.replacing(#""\#(field)":1"#, with: #""\#(field)":-1"#)

        #expect(negative != text)
        #expect(throws: Never.self) { try Test::Test.Environment.coder.parse(text) }
        #expect(throws: JSON.Error.self) { try Test::Test.Environment.coder.parse(negative) }
    }

    @Test
    func `a count above the integers of JSON is refused when written`() {
        for environment in [Self.environment(physical: .max), Self.environment(logical: .max), Self.environment(memory: .max)] {
            #expect(throws: JSON.Error.self) { try JSON.text(environment) }
        }
    }

    static func environment(physical: UInt = 1, logical: UInt = 1, memory: UInt = 1) -> Test::Test.Environment {
        .init(
            architecture: "a",
            processors: .init(physical: Cardinal(physical), logical: Cardinal(logical)),
            memoryBytes: Cardinal(memory),
            version: .init(system: "o", swift: "6"),
            optimization: .debug,
            features: .init(nonisolatedNonsendingByDefault: true, strictMemorySafety: true)
        )
    }
}
