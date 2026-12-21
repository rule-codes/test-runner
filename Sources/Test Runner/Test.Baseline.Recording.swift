import Environment

extension Test.Baseline {
    @frozen public enum Recording: Swift.String, Sendable {
        case normal

        case all

        case never
    }
}

extension Test.Baseline.Recording {
    public static var current: Self {
        guard let value = Environment.read("SWIFT_BENCHMARK_RECORD") else {
            return .normal
        }
        switch value.lowercased() {
        case "all": return .all
        case "never": return .never
        default: return .normal
        }
    }
}
