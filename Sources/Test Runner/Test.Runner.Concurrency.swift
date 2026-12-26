extension Test.Runner {
    @frozen public enum Concurrency {
        case automatic

        case serial

        case limited(Int)
    }
}

extension Test.Runner.Concurrency: Swift.Equatable {}
extension Test.Runner.Concurrency: Swift.Hashable {}
