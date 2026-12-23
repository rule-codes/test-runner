import Environment
import File_System
import JSON
import JSON_Schema
import Test_Runner_Test_Support
import Testing

@testable import Test_Runner

extension Test::Test.Complexity {
    @Suite(.timeLimit(.minutes(1)))
    struct `Measured Tests` {
        static func schema(_ shape: JSON.Shape, accepts text: Swift.String) throws -> Bool {
            try `Test.Reporter.Schema Tests`.Test.Unit.schema(of: shape).validate(JSON.parse(text).value).isEmpty
        }
    }
}

extension Test::Test.Complexity.`Measured Tests` {
    @Test(arguments: [false, true])
    func `a measured operation is classified over every size`(isAsync: Bool) async {
        let diagnostic: Test::Test.Complexity.Diagnostic =
            if isAsync {
                await Test::Test.Complexity.analyze(sizes: [64, 16, 32], warmup: 1, iterations: 2, diagnostic: .unprinted) { (size: Int) async in
                    _ = (0..<size).reduce(0, &+)
                }
            } else {
                Test::Test.Complexity.analyze(sizes: [64, 16, 32], warmup: 1, iterations: 2, diagnostic: .unprinted) { (size: Int) in
                    _ = (0..<size).reduce(0, &+)
                }
            }

        #expect(diagnostic.points.map(\.size) == [16, 32, 64])
    }

    @Test
    func `the JSON of an inconclusive result gives its reasons`() {
        let diagnostic = Test::Test.Complexity.analyze(sizes: [10, 20], diagnostic: .unprinted) { (_: Int) in Cardinal.one }

        #expect(!diagnostic.result.reasons.isEmpty)
        #expect(diagnostic.json().contains("\(diagnostic.result.reasons[0])"))
    }

    @Test
    func `the recorded shapes accept what is written`() throws {
        let measurement = Test::Test.Benchmark.Measurement(durations: [.milliseconds(1)])
        let environment = Test::Test.Environment.capture()
        let record = Test::Test.History.Record(
            timestamp: .init(secondsSinceUnixEpoch: 1),
            test: .stub("t"),
            metric: .median,
            value: .milliseconds(1),
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: nil,
            outliers: nil
        )
        let baseline = Test::Test.Complexity.Baseline(complexity: .linear, exponent: 1, confidence: .high, rSquared: 1)

        #expect(try Self.schema(Test::Test.Benchmark.Measurement.coder.shape, accepts: measurement.value().serialize()))
        #expect(try Self.schema(Test::Test.Environment.coder.shape, accepts: environment.value().serialize()))
        #expect(try Self.schema(Test::Test.History.Record.coder.shape, accepts: record.text()))
        #expect(try Self.schema(Test::Test.Complexity.Baseline.coder.shape, accepts: baseline.value().serialize()))
    }

    @Test
    func `a baseline key saves the first result and compares the next one with it`() async {
        await #expect(processExitsWith: .success) {
            try File.Directory.temporary { directory in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))
                func analyze() -> Test::Test.Complexity.Diagnostic {
                    Test::Test.Complexity.analyze(sizes: [10, 100, 1000], baselineKey: "linear", diagnostic: .unprinted) { (size: Int) in
                        Cardinal(UInt(size))
                    }
                }

                precondition(analyze().baselineComparison == nil, "there is nothing to compare the first result with")
                precondition(analyze().baselineComparison != nil, "the second result is compared with the saved one")
            }
        }
    }
}
