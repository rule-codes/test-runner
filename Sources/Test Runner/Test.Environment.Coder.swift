import Cardinal
public import JSON

extension Test.Environment {
    public struct Coder: JSON.Coding, Sendable {
        let object = JSON.Object(
            JSON.Member("architecture", JSON.String()),
            JSON.Member("physical_cores", JSON.Number<Int>()),
            JSON.Member("logical_cores", JSON.Number<Int>()),
            JSON.Member("memory_bytes", JSON.Number<Int>()),
            JSON.Member("os", JSON.String()),
            JSON.Member("swift_version", JSON.String()),
            JSON.Member("optimization", JSON.String()),
            JSON.Member(
                "features",
                JSON.Object(
                    JSON.Member("NonisolatedNonsendingByDefault", JSON.Bool(), absent: false),
                    JSON.Member("StrictMemorySafety", JSON.Bool(), absent: false)
                ),
                absent: (false, false)
            ),
            JSON.Member("fingerprint", JSON.String(), absent: "")
        )

        public init() {}
    }
}

extension Test.Environment.Coder {
    public typealias Input = JSON.Span.Stream
    public typealias Output = Test.Environment
    public typealias Failure = JSON.Error

    public var shape: JSON.Shape { object.shape }

    public func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Test.Environment {
        let output = try object.parse(&input)
        guard let physical = UInt(exactly: output.1),
            let logical = UInt(exactly: output.2),
            let memory = UInt(exactly: output.3)
        else {
            throw .typeMismatch(expected: "nonnegative hardware counts", got: "negative value")
        }
        return Test.Environment(
            architecture: output.0,
            processors: .init(physical: Cardinal(physical), logical: Cardinal(logical)),
            memoryBytes: Cardinal(memory),
            version: .init(system: output.4, swift: output.5),
            optimization: .init(rawValue: output.6),
            features: .init(nonisolatedNonsendingByDefault: output.7.0, strictMemorySafety: output.7.1)
        )
    }

    public func serialize(_ output: borrowing Test.Environment, into buffer: inout Self.Buffer) throws(JSON.Error) {
        guard let memory = Int(exactly: output.memoryBytes) else {
            throw .typeMismatch(expected: "memory capacity as a JSON integer", got: "\(output.memoryBytes)")
        }
        guard let physical = Int(exactly: output.processors.physical),
            let logical = Int(exactly: output.processors.logical)
        else {
            throw .typeMismatch(expected: "CPU counts as JSON integers", got: "\(output.processors)")
        }
        try object.serialize(
            (
                output.architecture,
                physical,
                logical,
                memory,
                output.version.system,
                output.version.swift,
                output.optimization.description,
                (output.features.nonisolatedNonsendingByDefault, output.features.strictMemorySafety),
                output.fingerprint
            ),
            into: &buffer
        )
    }
}

extension Test.Environment: JSON.Coded {
    public static var coder: Coder { Coder() }
}
