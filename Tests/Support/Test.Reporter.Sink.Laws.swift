public import Test_Runner

extension Test::Test.Reporter.Sink {
    public enum Laws {}
}

extension Test::Test.Reporter.Sink.Laws {
    public static func delivers<Implementation: Test::Test.Reporter.Sink.Implementation>(
        _ events: [Test::Test.Event],
        to implementation: Implementation,
        received: () async -> [Test::Test.Event]
    ) async -> Bool {
        let sink = Test::Test.Reporter.Sink(implementation)
        let sender = sink.sender
        for (offset, event) in events.enumerated() {
            if offset.isMultiple(of: 2) {
                await sink.send(event)
            } else {
                await sender.send(event)
            }
        }
        await sink.finish()
        return await received().map(\.kind) == events.map(\.kind)
    }
}
