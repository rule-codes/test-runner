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
