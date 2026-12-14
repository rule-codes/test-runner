import Synchronization
public import Test

extension Test {
    @frozen public enum Teardown {
    }
}

extension Test.Teardown {
    // swift-linter:disable:next lock without reason
    // REASON: register is synchronous so that code that is not async can schedule a teardown; an actor would make it async.
    static let actions = Mutex<[@Sendable () async -> Void]>([])

    public static func register(_ action: @Sendable @escaping () async -> Void) {
        actions.withLock { $0.append(action) }
    }

    public static func drain() async {
        let pending = actions.withLock { actions in
            defer { actions.removeAll() }
            return actions
        }
        for action in pending { await action() }
    }
}
