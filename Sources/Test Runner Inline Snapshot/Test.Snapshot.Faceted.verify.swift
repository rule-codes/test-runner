#if SwiftSyntax
    import File_System
    public import Path
    public import Snapshot
    public import Test
    import Test_Runner_Dependency

    public func verify<Value: Sendable>(
        of value: Value,
        as faceted: Snapshot.Faceted<Value, Swift.String>,
        named name: Swift.String? = nil,
        record recording: Test::Test.Snapshot.Recording? = nil,
        matches: [Swift.String: () -> Swift.String] = [:],
        filePath: Path = #filePath,
        line: Text.Line.Number = #line,
        column: Text.Line.Column = #column,
        function: Swift.String = #function
    ) async -> Swift.String? {
        let mode = Test::Test.Snapshot.Configuration.resolve(recording: recording)

        let primaryActual: Swift.String
        do throws(Snapshot.Error) {
            primaryActual = try await faceted.primary.capture(value)
        } catch {
            return "[primary] Failed to capture snapshot: \(error)"
        }
        let primaryName = name ?? "primary"

        if let failure = Test::Test.Snapshot.Storage.resolve(
            actual: primaryActual,
            strategy: faceted.primary,
            name: primaryName,
            mode: mode,
            filePath: filePath,
            function: function
        ) {
            return "[primary] \(failure)"
        }

        for facet in faceted.facets {
            let facetName = facet.name
            let facetStrategy = facet.strategy
            let facetActual: Swift.String
            do throws(Snapshot.Error) {
                facetActual = try await facetStrategy.capture(value)
            } catch {
                return "[\(facetName)] Failed to capture snapshot: \(error)"
            }

            if let expectedClosure = matches[facetName] {
                if let failure = Test::Test.Snapshot.Inline.resolve(
                    actual: facetActual,
                    strategy: facetStrategy,
                    expected: expectedClosure,
                    mode: mode,
                    filePath: filePath,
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
                    filePath: filePath,
                    function: function
                ) {
                    return "[\(facetName)] \(failure)"
                }
            }
        }

        return nil
    }
#endif
