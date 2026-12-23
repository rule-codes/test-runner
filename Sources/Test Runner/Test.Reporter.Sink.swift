public import Test

extension Test.Reporter {
    @frozen public struct Sink: ~Copyable, Sendable {
        private let _send: @Sendable (Test.Event) async -> Void
        private let _finish: @Sendable () async -> Void

        public init(_ impl: some Implementation) {
            self._send = { event in await impl.send(event) }
            self._finish = { await impl.finish() }
        }

    }
}

extension Test.Reporter.Sink {
    public func send(_ event: Test.Event) async {
        await _send(event)
    }

    public consuming func finish() async {
        await _finish()
    }

    public var sender: Sender {
        Sender(_send: _send)
    }
}
