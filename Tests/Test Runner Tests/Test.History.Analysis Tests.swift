import Test_Runner_Test_Support
import Testing
import Time

enum `Test.History.Analysis Tests` {}

extension `Test.History.Analysis Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

private func _makeRecord(
    secondsSinceUnixEpoch: Int64,
    value: Swift.Duration,
    name: Swift.String = "t",
    module: Swift.String = "M"
) -> Test::Test.History.Record {
    let id = Test::Test.ID.stub(name, module: module)
    let measurement = Test::Test.Benchmark.Measurement(durations: [value])
    let environment = Test::Test.Environment.capture()

    return Test::Test.History.Record(
        timestamp: Time::Time.Instant(secondsSinceUnixEpoch: secondsSinceUnixEpoch),
        test: id,
        metric: .median,
        value: value,
        measurement: measurement,
        environment: environment,
        coefficientOfVariation: nil,
        outliers: nil
    )
}

private let _noTrend = Test::Test.Benchmark.Trend.Interpretation.none

extension `Test.History.Analysis Tests`.Test.Unit {
    @Test
    func `detects increasing trend from degrading records`() {
        let records = (0..<10).map { i in
            _makeRecord(
                secondsSinceUnixEpoch: Int64(i),
                value: .milliseconds(10 + i * 5)
            )
        }

        let analysis = Test::Test.History.Analysis.analyze(records)
        #expect(analysis != nil)
        #expect(analysis?.trend.interpretation == .increasing)
        #expect(analysis?.records == 10)
    }

    @Test
    func `detects decreasing trend from improving records`() {
        let records = (0..<10).map { i in
            _makeRecord(
                secondsSinceUnixEpoch: Int64(i),
                value: .milliseconds(100 - i * 5)
            )
        }

        let analysis = Test::Test.History.Analysis.analyze(records)
        #expect(analysis != nil)
        #expect(analysis?.trend.interpretation == .decreasing)
    }

    @Test
    func `computes overall change correctly`() {
        let records = [
            _makeRecord(secondsSinceUnixEpoch: 1, value: .milliseconds(100)),
            _makeRecord(secondsSinceUnixEpoch: 2, value: .milliseconds(110)),
            _makeRecord(secondsSinceUnixEpoch: 3, value: .milliseconds(120)),
        ]

        let analysis = Test::Test.History.Analysis.analyze(records)
        #expect(analysis != nil)

        if let analysis {
            #expect(abs(analysis.overallChange - 0.2) < 0.001)
        }
    }

    @Test
    func `earliest and latest values match temporal order`() {
        let records = [
            _makeRecord(secondsSinceUnixEpoch: 3, value: .milliseconds(30)),
            _makeRecord(secondsSinceUnixEpoch: 1, value: .milliseconds(10)),
            _makeRecord(secondsSinceUnixEpoch: 2, value: .milliseconds(20)),
        ]

        let analysis = Test::Test.History.Analysis.analyze(records)
        #expect(analysis != nil)

        if let analysis {
            let earliestDiff = abs(analysis.earliest.in.seconds - 0.010)
            let latestDiff = abs(analysis.latest.in.seconds - 0.030)
            #expect(earliestDiff < 0.001)
            #expect(latestDiff < 0.001)
        }
    }
}

extension `Test.History.Analysis Tests`.Test.`Edge Case` {
    @Test
    func `returns nil with fewer than 3 records`() {
        let records = [
            _makeRecord(secondsSinceUnixEpoch: 1, value: .milliseconds(10)),
            _makeRecord(secondsSinceUnixEpoch: 2, value: .milliseconds(20)),
        ]

        #expect(Test::Test.History.Analysis.analyze(records) == nil)
    }

    @Test
    func `returns nil with empty records`() {
        #expect(Test::Test.History.Analysis.analyze([]) == nil)
    }

    @Test
    func `stable values produce no significant trend`() {
        let records = [
            _makeRecord(secondsSinceUnixEpoch: 1, value: .milliseconds(10)),
            _makeRecord(secondsSinceUnixEpoch: 2, value: .milliseconds(10)),
            _makeRecord(secondsSinceUnixEpoch: 3, value: .milliseconds(10)),
        ]

        let analysis = Test::Test.History.Analysis.analyze(records)
        #expect(analysis != nil)
        #expect(analysis?.trend.interpretation == _noTrend)
        #expect(analysis?.overallChange == 0.0)
    }
}

extension `Test.History.Analysis Tests`.Test.`Edge Case` {
    @Test
    func `a history that starts at zero has no relative change`() {
        let records = [0, 5, 10].enumerated().map { _makeRecord(secondsSinceUnixEpoch: Int64($0.offset), value: .milliseconds($0.element)) }

        #expect(Test::Test.History.Analysis.analyze(records)?.overallChange == 0)
        #expect(Test::Test.History.Analysis.analyze(records)?.records == 3)
    }
}
