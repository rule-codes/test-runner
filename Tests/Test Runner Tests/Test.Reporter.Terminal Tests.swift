import Test_Runner_Test_Support
import Testing

extension Test::Test.Reporter {
    @Suite(.timeLimit(.minutes(1)))
    struct `Terminal Tests` {}
}

extension Test::Test.Reporter.`Terminal Tests` {
    @Test
    func `the console reporter prints each outcome and the totals`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            var registry = Test::Test.Plan.Registry()
            registry.add(id: .stub("passes")) { expect(true) }
            registry.add(id: .stub("differs")) { expect(1, equals: 2, "the counts") }
            registry.add(id: .stub("off"), modifiers: [.disabled("not today")]) {}
            _ = await Test::Test.Runner(reporter: .console).run(registry.finalize())
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)

        #expect(output.contains("Test run started"))
        #expect(output.contains("passes"))
        #expect(output.contains("the counts"))
        #expect(output.contains("not today"))
        #expect(output.contains("Passed:  1"))
        #expect(output.contains("Failed:  1"))
        #expect(output.contains("Skipped: 1"))
        #expect(output.contains("Issues:  1"))
    }
}
