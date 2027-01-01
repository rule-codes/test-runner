import Environment
import File_System
import JSON
import JSON_Schema
import Standard_Library_Extensions_Test_Support
import Test_Runner_Test_Support
import Testing

@testable import Test_Runner

extension Test::Test.Complexity {
    @Suite(.hang)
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

extension Test::Test.Complexity.`Measured Tests` {
    private struct Stop: Swift.Error {}

    @Test
    func `each size is run for its warmup and its iterations`() async {
        var runs: [Int] = []
        Test::Test.Complexity.analyze(sizes: [2, 1], warmup: 2, iterations: 3, diagnostic: .unprinted) { (size: Int) in runs.append(size) }
        #expect(runs == [1, 1, 1, 1, 1, 2, 2, 2, 2, 2])

        runs = []
        await Test::Test.Complexity.analyze(sizes: [2, 1], warmup: 2, iterations: 3, diagnostic: .unprinted) { (size: Int) async in runs.append(size) }
        #expect(runs == [1, 1, 1, 1, 1, 2, 2, 2, 2, 2])
    }

    @Test(.bug("https://github.com/rule-codes/Issues/issues/430"))
    func `the time of an operation is measured`() async {
        func tick() {
            let start = ContinuousClock.now
            while ContinuousClock.now == start {}
        }
        let measured = Test::Test.Complexity.analyze(sizes: [1, 2], warmup: 0, iterations: 1, diagnostic: .unprinted) { (_: Int) in tick() }
        #expect(measured.points.count == 2 && measured.points.allSatisfy { $0.metric > .zero })

        let awaited = await Test::Test.Complexity.analyze(sizes: [1, 2], warmup: 0, iterations: 1, diagnostic: .unprinted) { (_: Int) async in tick() }
        #expect(awaited.points.count == 2 && awaited.points.allSatisfy { $0.metric > .zero })
    }

    @Test
    func `a cost counts as nanoseconds, by size`() async {
        let costs = Test::Test.Complexity.analyze(sizes: [20, 10], diagnostic: .unprinted) { (size: Int) in Cardinal(UInt(size)) }
        #expect(costs.points.map(\.size) == [10, 20])
        #expect(costs.points.map(\.metric) == [.nanoseconds(10), .nanoseconds(20)])

        let awaited = await Test::Test.Complexity.analyze(sizes: [20, 10], diagnostic: .unprinted) { (_: Int) async in Cardinal.max }
        #expect(awaited.points.map(\.size) == [10, 20])
        #expect(awaited.points.map(\.metric) == [.nanoseconds(Int.max), .nanoseconds(Int.max)])
    }

    @Test
    func `more iterations than memory can hold start, and end with the first error`() async {
        #expect(throws: Stop.self) {
            try Test::Test.Complexity.analyze(sizes: [1], warmup: 0, iterations: 1_125_899_906_842_624, diagnostic: .unprinted) { (_: Int) throws(Stop) in throw Stop() }
        }
        await #expect(throws: Stop.self) {
            try await Test::Test.Complexity.analyze(sizes: [1], warmup: 0, iterations: 1_125_899_906_842_624, diagnostic: .unprinted) { (_: Int) async throws(Stop) in
                throw Stop()
            }
        }
    }

    private static func analyzeInEachWay(_ output: Test::Test.Complexity.Diagnostic.Output) async {
        Test::Test.Complexity.analyze(sizes: [1], warmup: 0, iterations: 1, diagnostic: output) { (_: Int) in }
        await Test::Test.Complexity.analyze(sizes: [1], warmup: 0, iterations: 1, diagnostic: output) { (_: Int) async in }
        Test::Test.Complexity.analyze(sizes: [1], diagnostic: output) { (_: Int) in Cardinal.one }
        await Test::Test.Complexity.analyze(sizes: [1], diagnostic: output) { (_: Int) async in Cardinal.one }
    }

    @Test
    func `every way to analyze prints its diagnostic, and only when it is to be printed`() async throws {
        let printed = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            await Test::Test.Complexity.`Measured Tests`.analyzeInEachWay(.printed)
        }
        let unprinted = await #expect(processExitsWith: .success, observing: [\.standardOutputContent]) {
            await Test::Test.Complexity.`Measured Tests`.analyzeInEachWay(.unprinted)
        }
        let output = Swift.String(decoding: try #require(printed).standardOutputContent, as: UTF8.self)
        #expect(output.split(separator: "COMPLEXITY ANALYSIS", omittingEmptySubsequences: false).count == 5)
        let silent = Swift.String(decoding: try #require(unprinted).standardOutputContent, as: UTF8.self)
        #expect(!silent.contains("COMPLEXITY ANALYSIS"))
    }

    @Test
    func `a result that cannot be saved is still given`() async {
        await #expect(processExitsWith: .success) {
            try File.Directory.temporary { directory in
                let file = directory.path / "file"
                try File(file).write.atomic("no directory")
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(file))

                let diagnostic = Test::Test.Complexity.analyze(sizes: [1], baselineKey: "key", diagnostic: .unprinted) { (_: Int) in Cardinal.one }

                precondition(diagnostic.points.count == 1 && diagnostic.baselineComparison == nil, "the result, without a comparison")
            }
        }
    }

    @Test
    func `the recording mode decides which result stays saved`() async {
        await #expect(processExitsWith: .success) {
            try File.Directory.temporary { directory in
                try Environment.write("SWIFT_BENCHMARK_DIR", to: Swift.String(directory.path))
                func exponent(after mode: Swift.String, power: Int) throws -> Double? {
                    try Environment.write("SWIFT_BENCHMARK_RECORD", to: mode)
                    Test::Test.Complexity.analyze(sizes: [1, 10, 100, 1000, 10000], baselineKey: "key", diagnostic: .unprinted) { (size: Int) in
                        Cardinal(UInt((0..<power).reduce(1) { cost, _ in cost * size }))
                    }
                    return Test::Test.Complexity.Baseline.load(at: Test::Test.Complexity.Baseline.path(key: "key"))?.exponent.rounded()
                }

                let never = try exponent(after: "never", power: 1)
                precondition(never == nil, "never saves nothing")
                let first = try exponent(after: "normal", power: 1)
                precondition(first == 1, "normal saves the first result")
                let second = try exponent(after: "normal", power: 2)
                precondition(second == 1, "normal keeps the first result")
                let all = try exponent(after: "all", power: 2)
                precondition(all == 2, "all replaces it")
            }
        }
    }
}
