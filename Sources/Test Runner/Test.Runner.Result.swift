extension Test.Runner {
    @frozen public struct Result: Sendable {
        public let passed: Int

        public let failed: Int

        public let skipped: Int
    }
}

extension Test.Runner.Result {
    public var total: Int {
        passed + failed + skipped
    }

    public var hasFailures: Bool {
        failed > 0
    }

    public var allPassed: Bool {
        failed == 0
    }
}
