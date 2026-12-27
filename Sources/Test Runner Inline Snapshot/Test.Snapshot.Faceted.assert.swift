#if SwiftSyntax
    public import Path
    public import Snapshot
    public import Test

    @discardableResult
    public func snapshot<Value: Sendable>(
        of value: Value,
        as faceted: Snapshot.Faceted<Value, Swift.String>,
        named name: Swift.String? = nil,
        record recording: Test::Test.Snapshot.Recording? = nil,
        matches: [Swift.String: () -> Swift.String] = [:],
        fileID: Swift.String = #fileID,
        filePath: Path = #filePath,
        line: Text.Line.Number = #line,
        column: Text.Line.Column = #column,
        function: Swift.String = #function
    ) async -> Test::Test.Expectation {
        let location = Source.Location(fileID: fileID, filePath: filePath, line: line, column: column)

        if let failure = await verify(
            of: value,
            as: faceted,
            named: name,
            record: recording,
            matches: matches,
            filePath: filePath,
            line: line,
            column: column,
            function: function
        ) {
            return .record(
                failing: failure,
                sourceCode: "snapshot(of: ..., as: ...)",
                at: location
            )
        }

        return .record(
            passing: "snapshot(of: ..., as: ...)",
            at: location
        )
    }
#endif
