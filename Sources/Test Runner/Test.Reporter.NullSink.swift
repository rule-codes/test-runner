public import Test

extension Test.Reporter {
    public static var null: Test.Reporter {
        Test.Reporter {
            Sink(NullSink())
        }
    }
}

extension Test.Reporter {
    fileprivate final class NullSink: Sink.Implementation, Sendable {}
}

extension Test.Reporter.NullSink {
    func send(_ event: Test.Event) async {}
    func finish() async {}
}
