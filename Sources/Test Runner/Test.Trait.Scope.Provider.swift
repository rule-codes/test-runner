import Dependency
import File_System
import Kernel
import Kernel_Memory_Allocation
import Thread

#if os(Windows)
    import Microsoft_Windows_32_Kernel_Time
#else
    import ISO_9945_Kernel_Time
#endif

extension Test.Trait.Scope {
    @frozen public struct Provider: Sendable {
        public let id: Swift.String

        public let priority: Int

        public var shouldActivate: @Sendable (Test.Trait.Collection) -> Bool

        public var provide:
            @Sendable (
                Test.Plan.Entry,
                Test.Trait.Collection,
                @Sendable () async throws(Error) -> Void
            ) async throws(Error) -> Void

        public init(
            id: Swift.String,
            priority: some BinaryInteger,
            shouldActivate: @escaping @Sendable (Test.Trait.Collection) -> Bool,
            provide:
                @escaping @Sendable (
                    Test.Plan.Entry,
                    Test.Trait.Collection,
                    @Sendable () async throws(Error) -> Void
                ) async throws(Error) -> Void
        ) {
            self.id = id
            self.priority = Int(clamping: priority)
            self.shouldActivate = shouldActivate
            self.provide = provide
        }
    }
}

extension Test.Trait.Scope.Provider {
    public static var snapshot: Self {
        Self(
            id: "snapshot",
            priority: 300,
            shouldActivate: { $0[Test.Trait.Snapshot.self] != nil },
            provide: _snapshotScope
        )
    }

    @Sendable
    private static func _snapshotScope(
        _ entry: Test.Plan.Entry,
        _ traits: Test.Trait.Collection,
        _ operation: @Sendable () async throws(Error) -> Void
    ) async throws(Error) {
        guard let snapshot = traits[Test.Trait.Snapshot.self] else {
            preconditionFailure("the snapshot scope runs only for entries carrying the trait")
        }
        try await Dependency.Scope.with(
            { $0[Test.Snapshot.Configuration.Key.self] = snapshot.configuration },
            operation: operation
        )
    }
}

extension Test.Trait.Scope.Provider {
    public static var timed: Self {
        Self(
            id: "timed",
            priority: 50,
            shouldActivate: { $0[Test.Trait.Timed.self] != nil },
            provide: _timedScope
        )
    }

    @Sendable
    private static func _timedScope(
        _ entry: Test.Plan.Entry,
        _ traits: Test.Trait.Collection,
        _ operation: @Sendable () async throws(Error) -> Void
    ) async throws(Error) {
        guard let config = traits[Test.Trait.Timed.self] else {
            preconditionFailure("the timed scope runs only for entries carrying the trait")
        }

        for _ in 0..<config.iteration.warmup {
            try await operation()
        }

        var durations: [Swift.Duration] = []
        durations.reserveCapacity(config.iteration.count)
        var allocationStats: [Memory.Allocation.Statistics.Delta]? =
            config.evaluation.trackAllocations ? [] : nil

        while durations.count < config.iteration.count {
            let before =
                config.evaluation.trackAllocations
                ? Memory.Allocation.Statistics.capture()
                : nil
            let start = Clock::Clock.Continuous.now
            try await operation()
            durations.append(Clock::Clock.Continuous.now.offset - start.offset)
            if let before {
                let after = Memory.Allocation.Statistics.capture()
                allocationStats?.append(Memory.Allocation.Statistics.delta(from: before, to: after))
            }
        }

        let measurement = Test.Benchmark.Measurement(durations: durations)

        let environment = Test.Environment.capture()

        let root = Test.Baseline.Storage.root()

        var storedBaseline: Test.Benchmark.Measurement? = nil
        var comparison: Test.Comparison? = nil

        if config.evaluation.baselineTolerance != nil {
            let baselinePath = Test.Baseline.Storage.path(
                root: root,
                testID: entry.id,
                fingerprint: environment.fingerprint
            )
            let recording = Test.Baseline.Recording.current

            do throws(Thread.Pool.Error) {
                storedBaseline = try await Test.Baseline.Storage.load(at: baselinePath)
            } catch {}

            if let baseline = storedBaseline {
                comparison = Test.Comparison(
                    name: entry.id.name,
                    current: measurement,
                    baseline: baseline,
                    metric: config.evaluation.metric
                )

                if recording == .all {
                    do throws(Either<Thread.Pool.Error, Test.Baseline.Storage.Error>) {
                        try await Test.Baseline.Storage.save(measurement, to: baselinePath)
                    } catch {
                    }
                }
            } else {
                switch recording {
                case .normal, .all:
                    do throws(Either<Thread.Pool.Error, Test.Baseline.Storage.Error>) {
                        try await Test.Baseline.Storage.save(measurement, to: baselinePath)
                    } catch {
                    }

                case .never:
                    throw .baselineMissing(
                        test: entry.id.name,
                        path: Swift.String(baselinePath)
                    )
                }
            }
        }

        let cv = measurement.coefficientOfVariation
        let mad = measurement.deviation.medianAbsolute
        let outliers = measurement.outliers()
        let trend = Test.Benchmark.Trend(mannKendall: measurement.durations)

        let metricValue = config.evaluation.metric.extract(from: measurement)
        let exceeded = config.evaluation.threshold.map { metricValue > $0 } ?? false
        let factor: Double? =
            if let threshold = config.evaluation.threshold, exceeded {
                metricValue.in.seconds / threshold.in.seconds
            } else {
                nil
            }

        var historyAnalysis: Test.History.Analysis? = nil

        if Test.History.Storage.isEnabled {
            let record = Test.History.Record(
                timestamp: Test.Event.realtime(),
                test: entry.id,
                metric: config.evaluation.metric,
                value: metricValue,
                measurement: measurement,
                environment: environment,
                coefficientOfVariation: cv,
                outliers: outliers
            )

            do throws(Either<Thread.Pool.Error, Test.History.Storage.Error>) {
                try await Test.History.Storage.append(record, root: root)
            } catch {
            }

            let records: [Test.History.Record]
            do throws(Thread.Pool.Error) {
                records = try await Test.History.Storage.load(
                    root: root,
                    testID: entry.id,
                    fingerprint: environment.fingerprint
                )
            } catch {
                records = []
            }
            historyAnalysis = Test.History.Analysis.analyze(records)
        }

        let diagnostic = Test.Diagnostic(
            name: .init(
                test: entry.id.name,
                suite: entry.id.suite,
                qualified: entry.id.fullyQualifiedName
            ),
            metric: config.evaluation.metric,
            measurement: measurement,
            environment: environment,
            coefficientOfVariation: cv,
            medianAbsoluteDeviation: mad,
            outliers: outliers,
            trend: trend,
            threshold: config.evaluation.threshold,
            exceedanceFactor: factor,
            allocations: allocationStats,
            baseline: storedBaseline,
            comparison: comparison,
            historyAnalysis: historyAnalysis
        )

        await Test.Diagnostic.Collector.shared.append(diagnostic)

        if exceeded, let threshold = config.evaluation.threshold {
            throw .benchmarkFailed(
                .thresholdExceeded(
                    test: entry.id.name,
                    metric: config.evaluation.metric,
                    expected: threshold,
                    actual: metricValue
                )
            )
        }

        if let comparison, let tolerance = config.evaluation.baselineTolerance,
            comparison.change > tolerance
        {
            throw .benchmarkFailed(
                .regressionDetected(
                    test: entry.id.name,
                    metric: config.evaluation.metric,
                    baseline: comparison.values.baseline,
                    current: comparison.values.current,
                    regression: comparison.change,
                    tolerance: tolerance
                )
            )
        }
    }
}
