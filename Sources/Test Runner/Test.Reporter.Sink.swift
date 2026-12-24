public import Test

extension Test.Reporter {
    @frozen public struct Sink: ~Copyable, Sendable {
        private let implementation: any Implementation

        public init(_ implementation: some Implementation) {
            self.implementation = implementation
        }
    }
}

extension Test.Reporter.Sink {
    public func send(_ event: Test.Event) async {
        await implementation.send(event)
    }

    public consuming func finish() async {
        await implementation.finish()
    }

    public var sender: Sender {
        Sender(implementation: implementation)
    }
}
