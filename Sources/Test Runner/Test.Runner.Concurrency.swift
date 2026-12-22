extension Test.Runner {
    @frozen public enum Concurrency: Sendable {
        case automatic

        case serial

        case limited(Int)
    }
}
