public import Dependency
public import Test

extension Test.Attachment {
    @frozen public enum Key: Dependency.Key {
    }

    public static func record(_ attachment: Test.Attachment) {
        let collector: Test.Attachment.Collector = Dependency.Scope.current[Key.self] ?? Test.Attachment.collector
        collector.record(attachment)
    }

    public static func with<T, E: Swift.Error>(
        _ collector: Test.Attachment.Collector,
        operation: () async throws(E) -> T
    ) async throws(E) -> T {
        try await Dependency.Scope.with({ $0[Key.self] = collector }, operation: operation)
    }
}

extension Test.Attachment.Key {
    public static var liveValue: Test.Attachment.Collector? { nil }
    public static var testValue: Test.Attachment.Collector? { nil }
}
