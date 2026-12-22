#if SwiftSyntax
    import Testing
    import Test_Runner_Inline_Snapshot
    import Test_Runner_Test_Support
    import Test_Runner_Dependency

    extension Test::Test.Snapshot.Inline {
        @Suite
        struct `Inline Tests` {
            @Suite struct Unit {}
        }
    }

    extension Test::Test.Snapshot.Inline.`Inline Tests`.Unit {

        @Test(.timeLimit(.minutes(1)))
        func `snapshot registers passing expectation with collector`() async {
            let collector = Test::Test.Expectation.Collector()
            _ = await Test::Test.Expectation.Collector.with(collector) {
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "hello" })
            }
            let expectations = collector.drain()
            #expect(expectations.count == 1)
            if expectations.count == 1 {
                #expect(expectations[0].isPassing)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `snapshot registers failing expectation with collector`() async {
            let collector = Test::Test.Expectation.Collector()
            _ = await Test::Test.Expectation.Collector.with(collector) {
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "world" })
            }
            let expectations = collector.drain()
            #expect(expectations.count == 1)
            if expectations.count == 1 {
                #expect(expectations[0].isFailing)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `snapshot registers multiple expectations with collector`() async {
            let collector = Test::Test.Expectation.Collector()
            await Test::Test.Expectation.Collector.with(collector) {
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "hello" })
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "world" })
                await snapshot(as: .lines, record: .never, { "foo" }, matches: { "foo" })
            }
            let expectations = collector.drain()
            #expect(expectations.count == 3)
            if expectations.count == 3 {
                #expect(expectations[0].isPassing)
                #expect(expectations[1].isFailing)
                #expect(expectations[2].isPassing)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `async snapshot registers with collector`() async {
            let collector = Test::Test.Expectation.Collector()
            await Test::Test.Expectation.Collector.with(collector) {
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "hello" })
                await snapshot(as: .lines, record: .never, { "hello" }, matches: { "world" })
            }
            let expectations = collector.drain()
            #expect(expectations.count == 2)
            if expectations.count == 2 {
                #expect(expectations[0].isPassing)
                #expect(expectations[1].isFailing)
            }
        }
    }
#endif
