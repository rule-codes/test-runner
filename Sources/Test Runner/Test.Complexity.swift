public import Cardinal
import Kernel
public import Path
import Test

extension Test {
    public enum Complexity {}
}

extension Test.Complexity {
    @discardableResult
    public static func analyze<E: Swift.Error>(
        sizes: [Int],
        warmup: Cardinal = 2,
        iterations: Cardinal = 10,
        metric: Sample.Metric = .median,
        policy: Policy = .default,
        baselineKey: Path::Path.Stem? = nil,
        diagnostic output: Diagnostic.Output = .printed,
        operation: (Int) throws(E) -> Void
    ) throws(E) -> Diagnostic {
        let points = try _measure(
            sizes: sizes,
            warmup: Int(clamping: warmup),
            iterations: Int(clamping: iterations),
            metric: metric,
            operation: operation
        )

        return _finalize(
            points: points,
            metric: metric,
            policy: policy,
            baselineKey: baselineKey,
            printDiagnostic: output == .printed
        )
    }

    @discardableResult
    public static func analyze<E: Swift.Error>(
        sizes: [Int],
        warmup: Cardinal = 2,
        iterations: Cardinal = 10,
        metric: Sample.Metric = .median,
        policy: Policy = .default,
        baselineKey: Path::Path.Stem? = nil,
        diagnostic output: Diagnostic.Output = .printed,
        operation: (Int) async throws(E) -> Void
    ) async throws(E) -> Diagnostic {
        let points = try await _measureAsync(
            sizes: sizes,
            warmup: Int(clamping: warmup),
            iterations: Int(clamping: iterations),
            metric: metric,
            operation: operation
        )

        return _finalize(
            points: points,
            metric: metric,
            policy: policy,
            baselineKey: baselineKey,
            printDiagnostic: output == .printed
        )
    }
}

extension Test.Complexity {
    @discardableResult
    public static func analyze<E: Swift.Error>(
        sizes: [Int],
        policy: Policy = .default,
        baselineKey: Path::Path.Stem? = nil,
        diagnostic output: Diagnostic.Output = .printed,
        cost: (Int) throws(E) -> Cardinal
    ) throws(E) -> Diagnostic {
        var points: [(size: Int, metric: Swift.Duration)] = []
        points.reserveCapacity(sizes.count)
        for size in sizes.sorted() {
            points.append((size: size, metric: _duration(of: try cost(size))))
        }

        return _finalize(
            points: points,
            metric: .median,
            policy: policy,
            baselineKey: baselineKey,
            printDiagnostic: output == .printed
        )
    }

    @discardableResult
    public static func analyze<E: Swift.Error>(
        sizes: [Int],
        policy: Policy = .default,
        baselineKey: Path::Path.Stem? = nil,
        diagnostic output: Diagnostic.Output = .printed,
        cost: (Int) async throws(E) -> Cardinal
    ) async throws(E) -> Diagnostic {
        var points: [(size: Int, metric: Swift.Duration)] = []
        points.reserveCapacity(sizes.count)
        for size in sizes.sorted() {
            points.append((size: size, metric: _duration(of: try await cost(size))))
        }

        return _finalize(
            points: points,
            metric: .median,
            policy: policy,
            baselineKey: baselineKey,
            printDiagnostic: output == .printed
        )
    }

    private static func _duration(of cost: Cardinal) -> Swift.Duration {
        .nanoseconds(Int(clamping: cost))
    }
}

extension Test.Complexity {
    private static func _finalize(
        points: [(size: Int, metric: Swift.Duration)],
        metric: Sample.Metric,
        policy: Policy,
        baselineKey: Path::Path.Stem?,
        printDiagnostic: Bool
    ) -> Diagnostic {
        let evidence = Test.Benchmark.Complexity.evidence(
            from: points,
            classes: policy.candidates
        )

        let result = classify(evidence, under: policy)

        var diagnostic = Diagnostic(
            result: result,
            points: points,
            metric: metric,
            policy: policy
        )

        _handleBaseline(key: baselineKey, result: result, diagnostic: &diagnostic)

        if printDiagnostic {
            print(diagnostic.formatted())
        }

        return diagnostic
    }
}

extension Test.Complexity {
    private static func _measure<E: Swift.Error>(
        sizes: [Int],
        warmup: Int,
        iterations: Int,
        metric: Sample.Metric,
        operation: (Int) throws(E) -> Void
    ) throws(E) -> [(size: Int, metric: Swift.Duration)] {
        var points: [(size: Int, metric: Swift.Duration)] = []
        points.reserveCapacity(sizes.count)

        for size in sizes.sorted() {
            for _ in stride(from: 0, to: warmup, by: 1) {
                try operation(size)
            }

            var durations: [Swift.Duration] = []
            durations.reserveCapacity(Swift.min(iterations, 1_024))
            for _ in stride(from: 0, to: iterations, by: 1) {
                let start = Clock::Clock.Continuous.now
                try operation(size)
                durations.append(start.duration(to: Clock::Clock.Continuous.now))
            }

            points.append((size: size, metric: metric.extract(from: Test.Benchmark.Measurement(durations: durations))))
        }

        return points
    }

    private static func _measureAsync<E: Swift.Error>(
        sizes: [Int],
        warmup: Int,
        iterations: Int,
        metric: Sample.Metric,
        operation: (Int) async throws(E) -> Void
    ) async throws(E) -> [(size: Int, metric: Swift.Duration)] {
        var points: [(size: Int, metric: Swift.Duration)] = []
        points.reserveCapacity(sizes.count)

        for size in sizes.sorted() {
            for _ in stride(from: 0, to: warmup, by: 1) {
                try await operation(size)
            }

            var durations: [Swift.Duration] = []
            durations.reserveCapacity(Swift.min(iterations, 1_024))
            for _ in stride(from: 0, to: iterations, by: 1) {
                let start = Clock::Clock.Continuous.now
                try await operation(size)
                durations.append(start.duration(to: Clock::Clock.Continuous.now))
            }

            points.append((size: size, metric: metric.extract(from: Test.Benchmark.Measurement(durations: durations))))
        }

        return points
    }
}

extension Test.Complexity {
    private static func _handleBaseline(
        key: Path::Path.Stem?,
        result: Result,
        diagnostic: inout Diagnostic
    ) {
        guard let key else { return }

        let path = Baseline.path(key: key)
        let previous = Baseline.load(at: path)
        let current = Baseline(result: result)
        diagnostic.baselineComparison = previous.map { Baseline.Comparison(previous: $0, current: current) }

        let isSaved =
            switch Test.Baseline.Recording.current {
            case .all: true
            case .normal: previous == nil
            case .never: false
            }

        if isSaved {
            do throws(Test.Baseline.Storage.Error) {
                try current.save(to: path)
            } catch {
            }
        }
    }
}

extension Test.Complexity {
    public static func sizes(
        from: Cardinal,
        through: Cardinal
    ) -> [Int] {
        sizes(from: from, through: through, factor: 10)
    }

    public static func sizes(
        from: Cardinal,
        through: Cardinal,
        factor: some BinaryInteger
    ) -> [Int] {
        guard var current = Int(exactly: from) else { return [] }
        let through = Int(clamping: through)
        let factor = Int(exactly: factor)

        var result: [Int] = []
        while current <= through {
            result.append(current)
            guard let next = factor.map(current.multipliedReportingOverflow(by:)),
                !next.overflow,
                next.partialValue > current
            else { break }
            current = next.partialValue
        }
        return result
    }
}
