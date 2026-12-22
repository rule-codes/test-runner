public import Test

extension Test.Reporter.Sink {
    @frozen public struct Sender: Sendable {
        private let _send: @Sendable (Test.Event) async -> Void

        internal init(_send: @escaping @Sendable (Test.Event) async -> Void) {
            self._send = _send
        }
    }
}

extension Test.Reporter.Sink.Sender {
    public func send(_ event: Test.Event) async {
        await _send(event)
    }
}
