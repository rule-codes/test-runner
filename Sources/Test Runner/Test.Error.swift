import Binary
import Formatter
import IEC_80000_13_Formatting
import Kernel_Memory_Allocation

extension Test {
    @frozen public enum Error: Swift.Error, CustomStringConvertible {
        case benchmarkFailed(Test.Benchmark.Error)

        case allocationLimitExceeded(test: Swift.String, limit: Int, actual: Int)

        case memoryLeakDetected(test: Swift.String, netAllocations: Int, netBytes: Int)

        case peakMemoryExceeded(test: Swift.String, limit: Int, actual: Int)
    }
}

extension Test.Error {
    public var description: Swift.String {
        switch self {
        case .benchmarkFailed(let error):
            return error.description

        case .allocationLimitExceeded(let test, let limit, let actual):
            return """
                Memory allocation limit exceeded in '\(test)':
                Limit: \(limit.formatted(.bytes(.binary)))
                Actual: \(actual.formatted(.bytes(.binary)))
                Exceeded by: \(excess(of: actual, over: limit))
                """

        case .memoryLeakDetected(let test, let netAllocations, let netBytes):
            return """
                Memory leak detected in '\(test)':
                Net allocations: \(netAllocations)
                Net bytes: \(netBytes.formatted(.bytes(.binary)))
                """

        case .peakMemoryExceeded(let test, let limit, let actual):
            return """
                Peak memory limit exceeded in '\(test)':
                Limit: \(limit.formatted(.bytes(.binary)))
                Actual peak: \(actual.formatted(.bytes(.binary)))
                Exceeded by: \(excess(of: actual, over: limit))
                """
        }
    }
}

extension Test.Error {
    private func excess(of actual: Int, over limit: Int) -> Swift.String {
        (Int128(actual) - Int128(limit)).formatted(.bytes(.binary))
    }
}

extension Test.Error: Swift.Equatable {}
extension Test.Error: Swift.Hashable {}
