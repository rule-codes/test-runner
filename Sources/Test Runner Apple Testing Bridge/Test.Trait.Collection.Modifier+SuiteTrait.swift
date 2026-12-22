#if canImport(Testing)
    public import Testing
    public import Test
    import Test_Runner_Dependency

    extension Test::Test.Trait.Collection.Modifier:
        Testing.SuiteTrait, Testing.TestScoping
    {
        public var isRecursive: Bool { true }

        @concurrent
        public func provideScope(
            for test: Testing.Test,
            testCase: Testing.Test.Case?,
            performing function: @Sendable @concurrent () async throws -> Void
        ) async throws {
            if let snapshots {
                try await Test::Test.Snapshot.with(snapshots, operation: function)
            } else {
                try await function()
            }
        }
    }
#endif
