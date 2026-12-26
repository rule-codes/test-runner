extension Test.Runner {
    @frozen public struct Result {
        public let passed: Int

        public let failed: Int

        public let skipped: Int
    }
}

extension Test.Runner.Result {
    public var hasFailures: Bool {
        failed > 0
    }

    public var allPassed: Bool {
        failed == 0
    }
}

extension Test.Runner.Result: Swift.Equatable {}
extension Test.Runner.Result: Swift.Hashable {}
