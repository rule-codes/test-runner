#if SwiftSyntax
    import File_System
    public import Snapshot
    public import Test
    import Test_Runner_Dependency

    public func verify<Value: Sendable>(
        of value: Value,
        as faceted: Snapshot.Faceted<Value, Swift.String>,
        named name: Swift.String? = nil,
        record recording: Test::Test.Snapshot.Recording? = nil,
        matches: [Swift.String: () -> Swift.String] = [:],
        filePath: Swift.String = #filePath,
        line: Int = #line,
        column: Int = #column,
        function: Swift.String = #function
    ) async -> Swift.String? {
        let path = File.Path(stringLiteral: filePath)
        let mode = Test::Test.Snapshot.Configuration.resolve(recording: recording)

        let primaryActual = await faceted.primary.capture(value)
        let primaryName = name ?? "primary"

        if let failure = Test::Test.Snapshot.Storage.resolve(
            actual: primaryActual,
            strategy: faceted.primary,
            name: primaryName,
            mode: mode,
            filePath: path,
            function: function
        ) {
            return "[primary] \(failure)"
        }

        for facet in faceted.facets {
            let facetName = facet.name
            let facetStrategy = facet.strategy
            let facetActual = await facetStrategy.capture(value)

            if let expectedClosure = matches[facetName] {
                if let failure = Test::Test.Snapshot.Inline.resolve(
                    actual: facetActual,
                    strategy: facetStrategy,
                    expected: expectedClosure,
                    mode: mode,
                    filePath: path,
                    line: line,
                    column: column,
                    function: function
                ) {
                    return "[\(facetName)] \(failure)"
                }
            } else {
                let facetFullName = name.map { "\($0).\(facetName)" } ?? facetName
                if let failure = Test::Test.Snapshot.Storage.resolve(
                    actual: facetActual,
                    strategy: facetStrategy,
                    name: facetFullName,
                    mode: mode,
                    filePath: path,
                    function: function
                ) {
                    return "[\(facetName)] \(failure)"
                }
            }
        }

        return nil
    }
#endif
