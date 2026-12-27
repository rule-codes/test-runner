extension Test.Trait.Scope.Provider {
    public static var timeLimit: Self {
        Self(
            id: "timeLimit",
            priority: 100,
            shouldActivate: { $0.timeLimit != nil },
            provide: _timeLimitScope
        )
    }

    public static var exclusive: Self {
        Self(
            id: "exclusive",
            priority: 200,
            shouldActivate: { $0.exclusive != nil },
            provide: _exclusiveScope
        )
    }
}

extension Test.Trait.Scope.Provider {
    @Sendable
    private static func _timeLimitScope(
        _ entry: Test.Plan.Entry,
        _ traits: Test.Trait.Collection,
        _ operation: @Sendable () async throws(Error) -> Void
    ) async throws(Error) {
        guard let limit = traits.timeLimit, limit < .seconds(UInt32.max) else { return try await operation() }
        let outcome = await withoutActuallyEscaping(operation) { operation in
            await _outcome(of: operation, within: limit)
        }
        if case .failure(let error)? = outcome { throw error }
    }

    @Sendable
    private static func _exclusiveScope(
        _ entry: Test.Plan.Entry,
        _ traits: Test.Trait.Collection,
        _ operation: @Sendable () async throws(Error) -> Void
    ) async throws(Error) {
        guard let exclusive = traits.exclusive else { return try await operation() }
        let group = exclusive.group
        try await Test.Exclusion.Controller.shared.exclusive(
            group: group,
            operation
        )
    }
}

extension Test.Trait.Scope.Provider {
    private static func _outcome(
        of operation: @escaping @Sendable () async throws(Self.Error) -> Void,
        within limit: Swift.Duration
    ) async -> Swift.Result<Void, Self.Error>? {
        await withTaskGroup(of: Swift.Result<Void, Self.Error>?.self) { group in
            group.addTask {
                do throws(Self.Error) {
                    try await operation()
                    return .success(())
                } catch {
                    return .failure(error)
                }
            }
            group.addTask {
                do {
                    try await ContinuousClock().sleep(for: limit)
                    return .failure(.timeLimitExceeded(limit: limit))
                } catch {
                    return nil
                }
            }
            var outcome: Swift.Result<Void, Self.Error>?
            while case nil = outcome, let ended = await group.next() { outcome = ended }
            group.cancelAll()
            return outcome
        }
    }
}
