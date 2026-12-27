import Environment
import Test_Runner_Test_Support
import Testing

#if canImport(Glibc)
    import Glibc
#endif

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

extension Test::Test.Reporter.`Terminal Tests` {
    @Test
    func `each event is printed in its own form, without colors`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            try Environment.write("NO_COLOR", to: "1")
            let sink = Test::Test.Reporter.console.sink()
            for event in Self.events { await sink.send(event) }
            await sink.finish()
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)
        let printed = try #require(output.firstRange(of: "Test run started"))

        #expect(
            Swift.String(output[printed.lowerBound...]) == """
                Test run started
                  ▶ TestModule.first
                  ✓ first
                  ✓ first (2.5 s)
                  ✗ first
                  ○ first
                  ? first
                  ○ first (skipped)
                  ○ first (skipped): not today
                    ⚠ System error: broken
                    ⚠ System error: broken
                      one
                      two
                    ✗ a == b
                      at TestModule/Stub.swift:3:4
                      wrong
                    ✗ a == b
                      at TestModule/Stub.swift:3:4
                      differs
                      expected: 1
                      actual:   2

                      - 1
                      + 2
                      — why

                Test run complete:
                  Passed:  2
                  Failed:  1
                  Skipped: 4
                  Issues:  3

                """
        )
    }

    @Test
    func `a run in which nothing went wrong prints one total`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            try Environment.write("NO_COLOR", to: "1")
            let sink = Test::Test.Reporter.console.sink()
            await sink.send(.init(kind: .run.ended))
            await sink.finish()
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)

        #expect(output.hasSuffix("\nTest run complete:\n  Passed:  0\n"))
    }

    @Test
    func `each style of text has its color`() async throws {
        let exit = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            try Environment.write.unset("NO_COLOR")
            try Environment.write("FORCE_COLOR", to: "1")
            try Environment.write("TERM", to: "xterm-256color")
            let sink = Test::Test.Reporter.console.sink()
            for style in Test::Test.Text.Segment.Style.allCases {
                await sink.send(
                    .init(kind: .issueRecorded, issue: .init(kind: .system("x"), context: .init([.init("[\(style)]", style: style)])))
                )
            }
            await sink.finish()
        }
        let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)
        let lines = output.split(separator: "\n").filter { $0.contains("]") }.map { $0.drop { $0 == " " } }

        #expect(
            lines == [
                "[plain]", "\u{1B}[36m[identifier]\u{1B}[0m", "\u{1B}[33m[value]\u{1B}[0m", "\u{1B}[35m[keyword]\u{1B}[0m",
                "[punctuation]", "\u{1B}[1m[emphasis]\u{1B}[0m", "\u{1B}[2m[secondary]\u{1B}[0m", "\u{1B}[32m[success]\u{1B}[0m",
                "\u{1B}[1;31m[failure]\u{1B}[0m", "\u{1B}[33m[warning]\u{1B}[0m", "\u{1B}[32m[diffAdded]\u{1B}[0m",
                "\u{1B}[31m[diffRemoved]\u{1B}[0m", "\u{1B}[2m[diffContext]\u{1B}[0m",
            ]
        )
    }

    static var events: [Test::Test.Event] {
        let id = Test::Test.ID.stub("first")
        let expression = Test::Test.Expression(id: 1, code: "a == b", sourceLocation: .stub(line: 3, column: 4))
        let failure = Test::Test.Expectation.Failure(
            message: "differs",
            expected: .init(string: "1", typeDescription: "Int"),
            actual: .init(string: "2", typeDescription: "Int"),
            difference: "- 1\n+ 2",
            comment: "why"
        )
        return [
            .init(kind: .run.started),
            .init(kind: .test.started),
            .init(id: id, kind: .test.started),
            .init(kind: .test.ended, result: .passed),
            .init(id: id, kind: .test.ended, result: .passed),
            .init(id: id, kind: .test.ended, elapsed: .milliseconds(2500), result: .passed),
            .init(id: id, kind: .test.ended, result: .failed),
            .init(id: id, kind: .test.ended, result: .skipped),
            .init(id: id, kind: .test.ended),
            .init(kind: .test.skipped),
            .init(id: id, kind: .test.skipped),
            .init(id: id, kind: .test.skipped, reason: "not today"),
            .init(kind: .issueRecorded),
            .init(kind: .issueRecorded, issue: .init(kind: .system("broken"))),
            .init(kind: .issueRecorded, issue: .init(kind: .system("broken"), context: "one\ntwo")),
            .init(kind: .expectationChecked),
            .init(kind: .expectationChecked, expectation: .init(id: 1, expression: expression)),
            .init(kind: .expectationChecked, expectation: .init(id: 1, expression: expression, failure: .init(message: "wrong"))),
            .init(kind: .expectationChecked, expectation: .init(id: 1, expression: expression, failure: failure)),
            .init(kind: .planCreated),
            .init(kind: .plan, payload: "{}"),
            .init(kind: .run.ended),
        ]
    }
}

#if canImport(Glibc)
    extension Test::Test.Reporter.`Terminal Tests` {
        @Test
        func `what was printed before the process is killed is not lost in a buffer`() async throws {
            let exit = await #expect(processExitsWith: .signal(SIGKILL), observing: [\.standardOutputContent]) {
                guard let output = unsafe dlsym(nil, "stdout") else { return }
                let file = unsafe output.load(as: UnsafeMutablePointer<FILE>.self)
                precondition(unsafe setvbuf(file, .allocate(capacity: 65_536), _IOFBF, 65_536) == 0, "the output is buffered, as it is in a pipe")

                await Test::Test.Reporter.console.sink().send(.init(id: .stub("interrupted"), kind: .test.started))
                raise(SIGKILL)
            }
            let output = Swift.String(decoding: try #require(exit).standardOutputContent, as: UTF8.self)

            #expect(output.contains("▶ TestModule.interrupted\n"))
        }
    }
#endif
