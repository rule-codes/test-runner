public import Cardinal
import Kernel
import Time

// swift-format-ignore: AmbiguousTrailingClosureOverload
extension Test {
    @discardableResult
    public static func measure<T>(
        warmup: Cardinal = 0,
        iterations: Cardinal = 10,
        operation: () -> T
    ) -> (result: T, measurement: Test.Benchmark.Measurement) {
        for _ in 0..<Int(clamping: warmup) {
            _ = operation()
        }

        var durations: [Swift.Duration] = []
        durations.reserveCapacity(Int(clamping: iterations))
        var lastResult: T?

        for _ in 0..<Int(clamping: iterations) {
            let start = Clock::Clock.Continuous.now
            lastResult = operation()
            durations.append(Clock::Clock.Continuous.now.offset - start.offset)
        }

        guard let result = lastResult else {
            preconditionFailure("measure requires at least one iteration")
        }
        return (result, Test.Benchmark.Measurement(durations: durations))
    }

    @discardableResult
    public static func measure<T, E: Swift.Error>(
        warmup: Cardinal = 0,
        iterations: Cardinal = 10,
        operation: () async throws(E) -> T
    ) async throws(E) -> (result: T, measurement: Test.Benchmark.Measurement) {
        for _ in 0..<Int(clamping: warmup) {
            _ = try await operation()
        }

        var durations: [Swift.Duration] = []
        durations.reserveCapacity(Int(clamping: iterations))
        var lastResult: T?

        for _ in 0..<Int(clamping: iterations) {
            let start = Clock::Clock.Continuous.now
            lastResult = try await operation()
            durations.append(Clock::Clock.Continuous.now.offset - start.offset)
        }

        guard let result = lastResult else {
            preconditionFailure("measure requires at least one iteration")
        }
        return (result, Test.Benchmark.Measurement(durations: durations))
    }

    @discardableResult
    public static func time<T>(operation: () -> T) -> (result: T, duration: Swift.Duration) {
        let start = Clock::Clock.Continuous.now
        let result = operation()
        return (result, Clock::Clock.Continuous.now.offset - start.offset)
    }

    @discardableResult
    public static func time<T, E: Swift.Error>(
        operation: () async throws(E) -> T
    ) async throws(E) -> (result: T, duration: Swift.Duration) {
        let start = Clock::Clock.Continuous.now
        let result = try await operation()
        return (result, Clock::Clock.Continuous.now.offset - start.offset)
    }
}

extension Test {

    @available(*, deprecated, message: "warmup: and iterations: are Cardinal")
    @_disfavoredOverload
    @discardableResult
    public static func measure<T, Warmup: BinaryInteger, Iterations: BinaryInteger>(
        warmup: Warmup? = Int?.none,
        iterations: Iterations? = Int?.none,
        operation: () -> T
    ) -> (result: T, measurement: Test.Benchmark.Measurement) {
        measure(
            warmup: warmup.map { Cardinal(UInt(clamping: $0)) } ?? 0,
            iterations: iterations.map { Cardinal(UInt(clamping: $0)) } ?? 10,
            operation: operation
        )
    }

    @available(*, deprecated, message: "warmup: and iterations: are Cardinal")
    @_disfavoredOverload
    @discardableResult
    public static func measure<T, E: Swift.Error, Warmup: BinaryInteger, Iterations: BinaryInteger>(
        warmup: Warmup? = Int?.none,
        iterations: Iterations? = Int?.none,
        operation: () async throws(E) -> T
    ) async throws(E) -> (result: T, measurement: Test.Benchmark.Measurement) {
        try await measure(
            warmup: warmup.map { Cardinal(UInt(clamping: $0)) } ?? 0,
            iterations: iterations.map { Cardinal(UInt(clamping: $0)) } ?? 10,
            operation: operation
        )
    }
}
