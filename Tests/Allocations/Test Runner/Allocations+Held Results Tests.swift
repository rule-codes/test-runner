#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import File_System
    import JSON
    import Snapshot
    import Test
    import Test_Runner
    import Test_Runner_Dependency
    import Testing

    extension Allocations {
        private static let held: File.Path = "a"
        private static let saved: File.Path = "saved-baseline"
        private static let heldEnvironment = Test::Test.Environment.capture()
        private static let heldBaseline = Test::Test.Complexity.Baseline(complexity: .linear, exponent: 1, confidence: .high, rSquared: nil)

        @Test
        func `Snapshot.Strategy.json of a coded value by hand`() {
            Self.record("Snapshot.Strategy.json where Input: JSON.Coded & Sendable, Output == Swift.String", expected: 2) {
                Benchmark.consume(Snapshot.Strategy<Test::Test.Environment, Swift.String>.json)
            }
        }

        @Test
        func `Snapshot.Strategy.json(layout:keys:) of a coded value by hand`() {
            Self.record(
                "Snapshot.Strategy.json(layout: JSON.Layout, keys: JSON.Order) where Input: JSON.Coded & Sendable, Output == Swift.String",
                expected: 2
            ) {
                Benchmark.consume(Snapshot.Strategy<Test::Test.Environment, Swift.String>.json())
            }
        }

        @Test
        func `Snapshot.Strategy.structural of a coded value by hand`() {
            Self.record("Snapshot.Strategy.structural where Input: JSON.Coded & Sendable, Output == Swift.String", expected: 2) {
                Benchmark.consume(Snapshot.Strategy<Test::Test.Environment, Swift.String>.structural)
            }
        }

        @Test
        func `Snapshot.Strategy.structural(layout:keys:) of a coded value by hand`() {
            Self.record(
                "Snapshot.Strategy.structural(layout: JSON.Layout, keys: JSON.Order) where Input: JSON.Coded & Sendable, Output == Swift.String",
                expected: 2
            ) {
                Benchmark.consume(Snapshot.Strategy<Test::Test.Environment, Swift.String>.structural())
            }
        }

        @Test
        func `Test.Benchmark.Measurement.Coder.shape by hand`() {
            Self.record("Test.Benchmark.Measurement.Coder.shape", expected: 3) {
                Benchmark.consume(Test::Test.Benchmark.Measurement.coder.shape)
            }
        }

        @Test
        func `Test.Complexity.Baseline.Coder.shape by hand`() {
            Self.record("Test.Complexity.Baseline.Coder.shape", expected: 4) {
                Benchmark.consume(Test::Test.Complexity.Baseline.coder.shape)
            }
        }

        @Test
        func `Test.Environment.Coder.shape by hand`() {
            Self.record("Test.Environment.Coder.shape", expected: 4) { Benchmark.consume(Test::Test.Environment.coder.shape) }
        }

        @Test
        func `Test.History.Record.Coder.shape by hand`() {
            Self.record("Test.History.Record.Coder.shape", expected: 12) {
                Benchmark.consume(Test::Test.History.Record.coder.shape)
            }
        }

        @Test
        func `Test.Complexity.Baseline.Coder.serialize(_:into:) by hand`() {
            Self.record("Test.Complexity.Baseline.Coder.serialize(_:into:)", expected: 4) {
                var buffer: Test::Test.Complexity.Baseline.Coder.Buffer = []
                do { try Test::Test.Complexity.Baseline.coder.serialize(Self.heldBaseline, into: &buffer) } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `Test.Environment.Coder.serialize(_:into:) by hand`() {
            Self.record("Test.Environment.Coder.serialize(_:into:)", expected: 7) {
                var buffer: Test::Test.Environment.Coder.Buffer = []
                do { try Test::Test.Environment.coder.serialize(Self.heldEnvironment, into: &buffer) } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `Test.Reporter.sink() by hand`() {
            Self.record("Test.Reporter.sink()", expected: 1) {
                let sink = Test::Test.Reporter.console.sink()
                Benchmark.consume(sink.sender)
            }
        }

        @Test
        func `Test.Error.description of a limit by hand`() {
            Self.record("Test.Error.description", expected: 12) {
                Benchmark.consume(Test::Test.Error.allocationLimitExceeded(test: "a", limit: 1, actual: 2).description)
            }
        }

        @Test
        func `Test.Body.sync(_:) by hand`() {
            Self.record("Test.Body.sync(_:)", expected: 1) { Benchmark.consume(Test::Test.Body.sync { () throws(Never) in }) }
        }

        @Test
        func `Test.Body.async(_:) by hand`() {
            Self.record("Test.Body.`async`(_:)", expected: 1) {
                Benchmark.consume(Test::Test.Body.`async` { () async throws(Never) in })
            }
        }

        @Test
        func `Test.Complexity.Baseline.save(to:) by hand`() {
            Self.record("Test.Complexity.Baseline.save(to:)", expected: 18) {
                do { try Self.heldBaseline.save(to: Self.saved) } catch {}
            }
        }

        @Test
        func `Test.Runner.init(reporter:) by hand`() {
            Self.record("Test.Runner.init(reporter:)", expected: 1) {
                Benchmark.consume(Test::Test.Runner(reporter: .console))
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.snapshots(configuration:) by hand`() {
            Self.record("Test.Trait.Collection.Modifier.snapshots(configuration:)", expected: 1) {
                Benchmark.consume(Test::Test.Trait.Collection.Modifier.snapshots(configuration: .default))
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.snapshots(record:) by hand`() {
            Self.record("Test.Trait.Collection.Modifier.snapshots(record:)", expected: 1) {
                Benchmark.consume(Test::Test.Trait.Collection.Modifier.snapshots(record: .never))
            }
        }

        @Test
        func `Test.Trait.Collection.tags by hand`() {
            Self.record("Test.Trait.Collection.tags", expected: 2) { Benchmark.consume(Test::Test.Trait.Collection().tags) }
        }

        @Test
        func `Test.Snapshot.Storage.reference(at:) by hand`() {
            Self.record("Test.Snapshot.Storage.reference(at:)", expected: 3) {
                Benchmark.consume(Test::Test.Snapshot.Storage.reference(at: Self.held))
            }
        }

        @Test
        func `Test.Snapshot.Storage.ensure(directory:) by hand`() {
            Self.record("Test.Snapshot.Storage.ensure(directory:)", expected: 2) {
                do { try Test::Test.Snapshot.Storage.ensure(directory: Self.held) } catch {}
            }
        }

        @Test
        func `expect of a condition by hand`() {
            Self.record("expect(_:_:fileID:filePath:line:column:)", expected: 1) {
                Benchmark.consume(expect(true, filePath: Self.held))
            }
        }

        @Test
        func `expect of equal values by hand`() {
            Self.record("expect(_:equals:_:fileID:filePath:line:column:)", expected: 12) {
                Benchmark.consume(expect(1, equals: 1, filePath: Self.held))
            }
        }

        @Test
        func `require of a condition by hand`() {
            Self.record("require(_: Bool, _: Test.Text?, fileID: Swift.String, filePath: Path, line: Text.Line.Number, column: Text.Line.Column)", expected: 0) {
                do { try require(true, filePath: Self.held) } catch {}
            }
        }

        @Test
        func `require of a value by hand`() {
            Self.record("require(_: T?, _: Test.Text?, fileID: Swift.String, filePath: Path, line: Text.Line.Number, column: Text.Line.Column)", expected: 0) {
                do { Benchmark.consume(try require(Int?.some(1), filePath: Self.held)) } catch {}
            }
        }

        @Test
        func `require of equal values by hand`() {
            Self.record("require(_:equals:_:fileID:filePath:line:column:)", expected: 0) {
                do { try require(1, equals: 1, filePath: Self.held) } catch {}
            }
        }

        @Test
        func `Test.Complexity.analyze with a synchronous cost by hand`() {
            Self.record(
                "Test.Complexity.analyze(sizes: [Int], policy: Policy, baselineKey: Path.Stem?, diagnostic: Diagnostic.Output, cost: (Int) throws(E) -> Cardinal)",
                expected: 111
            ) {
                Benchmark.consume(Test::Test.Complexity.analyze(sizes: [1, 10, 100], cost: { _ in 1 }))
            }
        }

        @Test
        func `Test.Complexity.analyze with an asynchronous cost by hand`() {
            Self.record(
                "Test.Complexity.analyze(sizes: [Int], policy: Policy, baselineKey: Path.Stem?, diagnostic: Diagnostic.Output, cost: (Int) async throws(E) -> Cardinal)",
                expected: 111
            ) {
                let cost: (Int) async -> Cardinal = { _ in 1 }
                Benchmark.consume(await Test::Test.Complexity.analyze(sizes: [1, 10, 100], cost: cost))
            }
        }

        @Test
        func `Test.Complexity.analyze with a synchronous operation by hand`() {
            Self.record(
                "Test.Complexity.analyze(sizes: [Int], warmup: Cardinal, iterations: Cardinal, metric: Sample.Metric, policy: Policy, baselineKey: Path.Stem?, diagnostic: Diagnostic.Output, operation: (Int) throws(E) -> Void)",
                expected: 130
            ) {
                Benchmark.consume(Test::Test.Complexity.analyze(sizes: [1, 10, 100], operation: { _ in }))
            }
        }

        @Test
        func `Test.Complexity.analyze with an asynchronous operation by hand`() {
            Self.record(
                "Test.Complexity.analyze(sizes: [Int], warmup: Cardinal, iterations: Cardinal, metric: Sample.Metric, policy: Policy, baselineKey: Path.Stem?, diagnostic: Diagnostic.Output, operation: (Int) async throws(E) -> Void)",
                expected: 130
            ) {
                let operation: (Int) async -> Void = { _ in }
                Benchmark.consume(await Test::Test.Complexity.analyze(sizes: [1, 10, 100], operation: operation))
            }
        }
    }
#endif
