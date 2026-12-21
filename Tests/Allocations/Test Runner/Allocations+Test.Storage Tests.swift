#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import File_System
    import JSON
    import Source
    import Test
    import Test_Runner
    import Test_Runner_Test_Support
    import Testing
    import Time

    extension Allocations {
        private static let root: File.Path = "a"
        private static let id = Test::Test.ID.stub("a")
        private static let location = Source.Location.stub()
        private static let measurement = Test::Test.Benchmark.Measurement.with([1, 2, 3])
        private static let environment = Test::Test.Environment.capture()
        private static let record = Test::Test.History.Record(
            timestamp: Time::Time.Instant(secondsSinceUnixEpoch: 1),
            testID: Self.id,
            metric: .median,
            value: .milliseconds(1),
            measurement: Self.measurement,
            environment: Self.environment,
            coefficientOfVariation: nil,
            outliers: nil
        )
        private static let comparison = Test::Test.Comparison(name: "a", current: Self.measurement, baseline: Self.measurement)
        private static let expectation = Test::Test.Expectation.passing(sourceCode: "a", at: Self.location)
        private static let failed = Test::Test.Requirement.Failed(message: "a", sourceLocation: Self.location)
        private static let event = Test::Test.Event(kind: .run.started)

        private static func bytes(_ serialize: (inout [UInt8]) throws(JSON.Error) -> Void) -> [Byte] {
            var buffer: [UInt8] = []
            do { try serialize(&buffer) } catch {}
            return buffer.map { Byte(bitPattern: $0) }
        }

        private static let measurementJSON = Self.bytes { buffer throws(JSON.Error) in
            try Test::Test.Benchmark.Measurement.coder.serialize(Self.measurement, into: &buffer)
        }
        private static let environmentJSON = Self.bytes { buffer throws(JSON.Error) in
            try Test::Test.Environment.coder.serialize(Self.environment, into: &buffer)
        }
        private static let recordJSON = Self.bytes { buffer throws(JSON.Error) in
            try Test::Test.History.Record.coder.serialize(Self.record, into: &buffer)
        }
        private static let baselineJSON = Self.bytes { buffer throws(JSON.Error) in
            try Test::Test.Complexity.Baseline.coder.serialize(
                Test::Test.Complexity.Baseline(complexity: .linear, exponent: 1, confidence: .high, rSquared: nil),
                into: &buffer
            )
        }

        @Test
        func `Test.Baseline.Storage.path by hand`() {
            Self.record("Test.Baseline.Storage.path(root:testID:fingerprint:)", expected: 3) {
                Benchmark.consume(Test::Test.Baseline.Storage.path(root: Self.root, testID: Self.id, fingerprint: "a"))
            }
        }

        @Test
        func `Test.Baseline.Storage.save by hand`() {
            Self.record("Test.Baseline.Storage.save(_: Test.Benchmark.Measurement, to: File.Path)", expected: 31) {
                do { try Test::Test.Baseline.Storage.save(Self.measurement, to: Self.root) } catch {}
            }
        }

        @Test
        func `Test.Benchmark.Measurement.Coder.parse(_:) by hand`() {
            Self.record("Test.Benchmark.Measurement.Coder.parse(_:)", expected: 5) {
                let span = Self.measurementJSON.span
                var stream = JSON.Span.Stream(span)
                do { Benchmark.consume(try Test::Test.Benchmark.Measurement.coder.parse(&stream)) } catch {}
            }
        }

        @Test
        func `Test.Benchmark.Measurement.Coder.serialize(_:into:) by hand`() {
            Self.record("Test.Benchmark.Measurement.Coder.serialize(_:into:)", expected: 4) {
                var buffer: [UInt8] = []
                do { try Test::Test.Benchmark.Measurement.coder.serialize(Self.measurement, into: &buffer) } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `Test.Complexity.Baseline.Coder.parse(_:) by hand`() {
            Self.record("Test.Complexity.Baseline.Coder.parse(_:)", expected: 0) {
                let span = Self.baselineJSON.span
                var stream = JSON.Span.Stream(span)
                do { Benchmark.consume(try Test::Test.Complexity.Baseline.coder.parse(&stream)) } catch {}
            }
        }

        @Test
        func `Test.Environment.Coder.parse(_:) by hand`() {
            Self.record("Test.Environment.Coder.parse(_:)", expected: 4) {
                let span = Self.environmentJSON.span
                var stream = JSON.Span.Stream(span)
                do { Benchmark.consume(try Test::Test.Environment.coder.parse(&stream)) } catch {}
            }
        }

        @Test
        func `Test.History.Record.Coder.parse(_:) by hand`() {
            Self.record("Test.History.Record.Coder.parse(_:)", expected: 9) {
                let span = Self.recordJSON.span
                var stream = JSON.Span.Stream(span)
                do { Benchmark.consume(try Test::Test.History.Record.coder.parse(&stream)) } catch {}
            }
        }

        @Test
        func `Test.History.Record.Coder.serialize(_:into:) by hand`() {
            Self.record("Test.History.Record.Coder.serialize(_:into:)", expected: 16) {
                var buffer: [UInt8] = []
                do { try Test::Test.History.Record.coder.serialize(Self.record, into: &buffer) } catch {}
                Benchmark.consume(buffer)
            }
        }

        @Test
        func `Test.History.Record.init by hand`() {
            Self.record(
                "Test.History.Record.init(timestamp:testID:metric:value:measurement:environment:coefficientOfVariation:outliers:)",
                expected: 0
            ) {
                Benchmark.consume(
                    Test::Test.History.Record(
                        timestamp: Time::Time.Instant(secondsSinceUnixEpoch: 1),
                        testID: Self.id,
                        metric: .median,
                        value: .milliseconds(1),
                        measurement: Self.measurement,
                        environment: Self.environment,
                        coefficientOfVariation: nil,
                        outliers: nil
                    )
                )
            }
        }

        @Test
        func `Test.History.Storage.path by hand`() {
            Self.record("Test.History.Storage.path(root:testID:fingerprint:)", expected: 3) {
                Benchmark.consume(Test::Test.History.Storage.path(root: Self.root, testID: Self.id, fingerprint: "a"))
            }
        }

        @Test
        func `Test.History.Storage.append by hand`() {
            Self.record("Test.History.Storage.append(_: Test.History.Record, root: File.Path)", expected: 30) {
                do { try Test::Test.History.Storage.append(Self.record, root: Self.root) } catch {}
            }
        }

        @Test
        func `Test.History.Storage.load(root:testID:fingerprint:) by hand`() {
            Self.record("Test.History.Storage.load(root: File.Path, testID: Test.ID, fingerprint: Swift.String)", expected: 3) {
                Benchmark.consume(Test::Test.History.Storage.load(root: Self.root, testID: Self.id, fingerprint: "a"))
            }
        }

        @Test
        func `Test.History.Analysis.init by hand`() {
            Self.record("Test.History.Analysis.init(trend:records:latest:earliest:overallChange:)", expected: 0) {
                Benchmark.consume(
                    Test::Test.History.Analysis(
                        trend: Test::Test.Benchmark.Trend(z: 0, interpretation: .none),
                        records: 1,
                        latest: .milliseconds(1),
                        earliest: .milliseconds(1),
                        overallChange: 0
                    )
                )
            }
        }

        @Test
        func `Test.History.Analysis.analyze(_:) by hand`() {
            Self.record("Test.History.Analysis.analyze(_:)", expected: 1) {
                Benchmark.consume(Test::Test.History.Analysis.analyze([Self.record, Self.record]))
            }
        }

        @Test
        func `Test.Comparison.init by hand`() {
            Self.record("Test.Comparison.init(name:current:baseline:metric:)", expected: 0) {
                Benchmark.consume(Test::Test.Comparison(name: "a", current: Self.measurement, baseline: Self.measurement))
            }
        }

        @Test
        func `Test.Comparison.values by hand`() {
            Self.record("Test.Comparison.values", expected: 0) { Benchmark.consume(Self.comparison.values) }
        }

        @Test
        func `Test.Comparison.change by hand`() {
            Self.record("Test.Comparison.change", expected: 0) { Benchmark.consume(Self.comparison.change) }
        }

        @Test
        func `Test.Comparison.isRegression by hand`() {
            Self.record("Test.Comparison.isRegression", expected: 0) { Benchmark.consume(Self.comparison.isRegression) }
        }

        @Test
        func `Test.Comparison.isImprovement by hand`() {
            Self.record("Test.Comparison.isImprovement", expected: 0) { Benchmark.consume(Self.comparison.isImprovement) }
        }

        @Test
        func `Test.Comparison.formatted() by hand`() {
            Self.record("Test.Comparison.formatted()", expected: 5) { Benchmark.consume(Self.comparison.formatted()) }
        }

        @Test
        func `Test.Expectation.Collector.record(_:) by hand`() {
            Self.record("Test.Expectation.Collector.record(_:)", expected: 1) {
                Test::Test.Expectation.Collector().record(Self.expectation)
            }
        }

        @Test
        func `Test.Expectation.passing(sourceCode:at:) by hand`() {
            Self.record("Test.Expectation.passing(sourceCode:at:)", expected: 0) {
                Benchmark.consume(Test::Test.Expectation.passing(sourceCode: "a", at: Self.location))
            }
        }

        @Test
        func `Test.Expectation.failing(_:sourceCode:at:) by hand`() {
            Self.record("Test.Expectation.failing(_:sourceCode:at:)", expected: 1) {
                Benchmark.consume(Test::Test.Expectation.failing("a", sourceCode: "a", at: Self.location))
            }
        }

        @Test
        func `Test.Expectation.record(passing:at:) by hand`() {
            Self.record("Test.Expectation.record(passing:at:)", expected: 0) {
                Benchmark.consume(Test::Test.Expectation.record(passing: "a", at: Self.location))
            }
        }

        @Test
        func `Test.Expectation.record(failing:sourceCode:at:) by hand`() {
            Self.record("Test.Expectation.record(failing:sourceCode:at:)", expected: 10) {
                Benchmark.consume(Test::Test.Expectation.record(failing: "a", sourceCode: "a", at: Self.location))
            }
        }

        @Test
        func `Test.Requirement.Failed.init by hand`() {
            Self.record("Test.Requirement.Failed.init(message:sourceLocation:)", expected: 1) {
                Benchmark.consume(Test::Test.Requirement.Failed(message: "a", sourceLocation: Self.location))
            }
        }

        @Test
        func `Test.Requirement.Failed.description by hand`() {
            Self.record("Test.Requirement.Failed.description", expected: 3) { Benchmark.consume(Self.failed.description) }
        }

        @Test
        func `Test.Reporter.init(_:) by hand`() {
            Self.record("Test.Reporter.init(_:)", expected: 0) {
                Benchmark.consume(Test::Test.Reporter { Test::Test.Reporter.null.sink() })
            }
        }

        @Test
        func `Test.Reporter.Sink.init(_:) by hand`() {
            Self.record("Test.Reporter.Sink.init(_:)", expected: 3) {
                let sink = Test::Test.Reporter.Sink(Test::Test.Reporter.Spy())
                Benchmark.consume(sink.sender)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Test.Reporter.Sink.send(_:) by hand`() {
            Self.record("Test.Reporter.Sink.send(_:)", expected: 2) {
                let sink = Test::Test.Reporter.null.sink()
                await sink.send(Self.event)
            }
        }

        @Test
        func `Test.Reporter.Sink.finish() by hand`() {
            Self.record("Test.Reporter.Sink.finish()", expected: 1) {
                let sink = Test::Test.Reporter.null.sink()
                await sink.finish()
            }
        }

        @Test
        func `Test.Reporter.Sink.tee(_:_:) by hand`() {
            Self.record("Test.Reporter.Sink.tee(_:_:)", expected: 4) {
                let sink = Test::Test.Reporter.Sink.tee(Test::Test.Reporter.null.sink(), Test::Test.Reporter.null.sink())
                Benchmark.consume(sink.sender)
            }
        }

        @Test
        func `Test.Reporter.Sink.sender by hand`() {
            Self.record("Test.Reporter.Sink.sender", expected: 1) {
                let sink = Test::Test.Reporter.null.sink()
                Benchmark.consume(sink.sender)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Test.Reporter.Sink.Sender.send(_:) by hand`() {
            Self.record("Test.Reporter.Sink.Sender.send(_:)", expected: 2) {
                let sink = Test::Test.Reporter.null.sink()
                await sink.sender.send(Self.event)
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.time(limit:) by hand`() {
            Self.record("Test.Trait.Collection.Modifier.time(limit:)", expected: 1) {
                Benchmark.consume(Test::Test.Trait.Collection.Modifier.time(limit: .seconds(1)))
            }
        }

        @Test
        func `Test.Trait.Collection.subscript(_:) by hand`() {
            Self.record("Test.Trait.Collection.subscript(_:)", expected: 1) {
                Benchmark.consume(Test::Test.Trait.Collection()[Test::Test.Trait.Tag.self])
            }
        }

        @Test
        func `Test.Trait.Scope.Provider.init by hand`() {
            Self.record("Test.Trait.Scope.Provider.init(id:priority:shouldActivate:provide:)", expected: 0) {
                Benchmark.consume(
                    Test::Test.Trait.Scope.Provider(
                        id: "a",
                        priority: 1,
                        shouldActivate: { _ in true },
                        provide: { _, _, _ in }
                    )
                )
            }
        }

        @Test
        func `Test.expect(lessThan:) by hand`() {
            Self.record(
                "Test.expect(lessThan: Swift.Duration, warmup: Cardinal, iterations: Cardinal, metric: Test.Benchmark.Metric, operation: () -> T)",
                expected: 3
            ) {
                do { Benchmark.consume(try Test::Test.expect(lessThan: .seconds(1), iterations: 1) { 1 }) } catch {}
            }
        }

        @Test
        func `Test.expect(lessThan:) async by hand`() {
            Self.record(
                "Test.expect(lessThan: Swift.Duration, warmup: Cardinal, iterations: Cardinal, metric: Test.Benchmark.Metric, operation: () async -> T)",
                expected: 4
            ) {
                do { Benchmark.consume(try await Test::Test.expect(lessThan: .seconds(1), iterations: 1) { () async in 1 }) } catch {}
            }
        }

        @Test
        func `Test.expect(current:baseline:tolerance:metric:) by hand`() {
            Self.record("Test.expect(current:baseline:tolerance:metric:)", expected: 0) {
                do { try Test::Test.expect(current: Self.measurement, baseline: Self.measurement) } catch {}
            }
        }

        @Test
        func `Test.report(_:_:allocations:peakMemory:) by hand`() {
            Self.record("Test.report(_:_:allocations:peakMemory:)", expected: 10) {
                Test::Test.report("a", Self.measurement)
            }
        }

        @Test
        func `Test.report(comparisons:) by hand`() {
            Self.record("Test.report(comparisons:)", expected: 24) { Test::Test.report(comparisons: [Self.comparison]) }
        }
    }
#endif
