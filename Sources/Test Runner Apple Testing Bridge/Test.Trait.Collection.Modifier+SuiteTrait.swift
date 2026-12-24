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
            if isScoped {
                try await scoped(performing: function)
            } else {
                try await function()
            }
        }

        @inline(never)
        private var isScoped: Bool {
            if case .none = snapshots { false } else { true }
        }

        @inline(never)
        @concurrent
        private func scoped<E: Swift.Error>(
            performing function: @Sendable @concurrent () async throws(E) -> Void
        ) async throws(E) {
            guard let snapshots else { return try await function() }
            try await Test::Test.Snapshot.with(snapshots, operation: function)
        }
    }
#endif
