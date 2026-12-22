extension Test.Body {
    @usableFromInline internal enum Kind: Sendable {
        case sync(@Sendable () throws(Test.Body.Error) -> Void)
        case `async`(@Sendable () async throws(Test.Body.Error) -> Void)
    }
}
