public import Test

extension Test.Reporter.Sink {
    @frozen public struct Sender: Sendable {
        private let implementation: any Test.Reporter.Sink.Implementation

        internal init(implementation: some Test.Reporter.Sink.Implementation) {
            self.implementation = implementation
        }
    }
}

extension Test.Reporter.Sink.Sender {
    public func send(_ event: Test.Event) async {
        await implementation.send(event)
    }
}
