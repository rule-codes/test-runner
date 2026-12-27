import Test_Runner_Dependency
import Test_Runner_Test_Support
import Testing

extension Test::Test {
    @Suite
    struct `expect Tests` {
        @Suite struct Unit {}
    }
}

extension Test::Test.`expect Tests`.Unit {

    @Test
    func `a failing expect without a collector is recorded in Swift Testing`() {
        withKnownIssue {
            expect(false)
        }
    }

    @Test
    func `expect registers with collector when present`() {
        let collector = Test::Test.Expectation.Collector()
        Test::Test.Expectation.Collector.with(collector) {
            expect(true)
            expect(false)
        }
        let expectations = collector.drain()
        #expect(expectations.count == 2)
        if expectations.count == 2 {
            #expect(expectations[0].isPassing)
            #expect(expectations[1].isFailing)
        }
    }

    @Test
    func `expect equality registers with collector`() {
        let collector = Test::Test.Expectation.Collector()
        Test::Test.Expectation.Collector.with(collector) {
            expect(1, equals: 1)
            expect(1, equals: 2)
        }
        let expectations = collector.drain()
        #expect(expectations.count == 2)
        if expectations.count == 2 {
            #expect(expectations[0].isPassing)
            #expect(expectations[1].isFailing)
        }
    }

    @Test
    func `expect works without collector`() {
        let result = expect(true)
        #expect(result.isPassing)
    }
}

@Test
func `an assertion that fails outside a run is one issue of Swift Testing, at its own place`() {
    func reported(_ message: Swift.String, line: Text.Line.Number, _ assertion: () throws -> Void) {
        withKnownIssue {
            do { try assertion() } catch {}
        } matching: { issue in
            issue.comments.contains { $0.rawValue.contains(message) } && issue.sourceLocation?.line == Int(clamping: line.underlying)
        }
    }

    reported("Values are not equal: sizes", line: 11) { expect(1, equals: 2, "sizes", line: 11) }
    reported("Requirement failed: network", line: 12) { try require(false, "network", line: 12) }
    reported("Required value was nil: user", line: 13) { _ = try require(Int?.none, "user", line: 13) }
    reported("Values are not equal: names", line: 14) { try require("a", equals: "b", "names", line: 14) }
    reported("by hand", line: 15) {
        Test::Test.Expectation.record(failing: "by hand", sourceCode: "x", at: .stub(line: 15))
    }
}

@Test
func `an assertion that holds outside a run reports nothing`() throws {
    #expect(expect(1, equals: 1).isPassing)
    try require(true)
    try require(1, equals: 1)
    #expect(try require(Int?.some(3)) == 3)
    #expect(Test::Test.Expectation.record(passing: "x", at: .stub()).isPassing)
}
