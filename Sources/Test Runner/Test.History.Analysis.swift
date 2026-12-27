public import Cardinal
import Product_Macro
import Time

extension Test.History {
    @Memberwise
    @frozen public struct Analysis {
        public let trend: Test.Benchmark.Trend

        public let records: Cardinal

        public let latest: Swift.Duration

        public let earliest: Swift.Duration

        public let overallChange: Double
    }
}

extension Test.History.Analysis {
    public static func analyze(_ records: [Test.History.Record]) -> Self? {
        guard records.count >= 3,
            case let sorted = records.sorted(by: { $0.timestamp < $1.timestamp }),
            let earliest = sorted.first?.value,
            let latest = sorted.last?.value
        else { return nil }

        let values = sorted.map { $0.value }
        let trend = Test.Benchmark.Trend(mannKendall: values)

        let overallChange: Double
        if earliest > .zero {
            overallChange = (latest.in.seconds - earliest.in.seconds) / earliest.in.seconds
        } else {
            overallChange = 0.0
        }

        return Self(
            trend: trend,
            records: Cardinal(UInt(records.count)),
            latest: latest,
            earliest: earliest,
            overallChange: overallChange
        )
    }
}

extension Test.History.Analysis: Swift.Equatable {}
extension Test.History.Analysis: Swift.Hashable {}
