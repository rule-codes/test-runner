import Standard_Library_Extensions_Test_Support
import Test_Runner
import Test_Runner_Test_Support
import Testing

@Suite(.hang) struct `Test.Reporter.Sink.Laws Tests` {
    @Test func `A spy receives each event once and in order, however it was sent`() async {
        let spy = Test::Test.Reporter.Spy()
        let events: [Test::Test.Event] = [
            .init(kind: .run.started),
            .init(kind: .test.started),
            .init(kind: .test.ended),
            .init(kind: .run.ended),
        ]
        #expect(await Test::Test.Reporter.Sink.Laws.delivers(events, to: spy) { spy.events })
    }
}
