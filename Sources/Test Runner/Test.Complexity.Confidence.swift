extension Test.Complexity {
    @frozen public enum Confidence: Swift.String, Sendable, Hashable, Codable, CustomStringConvertible {
        case high

        case medium

        case low

        case inconclusive
    }
}

extension Test.Complexity.Confidence {
    public var description: Swift.String { rawValue }

    internal var order: Int {
        switch self {
        case .high: 3
        case .medium: 2
        case .low: 1
        case .inconclusive: 0
        }
    }
}
