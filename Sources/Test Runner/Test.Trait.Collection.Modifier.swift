public import Cardinal
public import Sample

extension Test.Trait.Collection {
    @frozen public struct Modifier: Sendable {
        internal let _apply: @Sendable (inout Test.Trait.Collection) -> Void

        package let snapshots: Test.Snapshot.Configuration?

        public init(_ apply: @escaping @Sendable (inout Test.Trait.Collection) -> Void) {
            self._apply = apply
            self.snapshots = nil
        }

        internal init(snapshots configuration: Test.Snapshot.Configuration) {
            self._apply = { $0[Test.Trait.Snapshot.self] = .init(configuration: configuration) }
            self.snapshots = configuration
        }
    }
}

extension Test.Trait.Collection.Modifier {
    public func apply(to collection: inout Test.Trait.Collection) {
        _apply(&collection)
    }
}

extension Test.Trait.Collection.Modifier {
    public static func time(limit duration: Swift.Duration) -> Self {
        Self { $0[Test.Trait.Timeout.self] = duration }
    }

    public static func tag(_ name: Swift.String) -> Self {
        Self { collection in
            var tags = collection[Test.Trait.Tag.self]
            tags.insert(name)
            collection[Test.Trait.Tag.self] = tags
        }
    }

    public static func enabled(if condition: @autoclosure () -> Bool, _ comment: Test.Text? = nil) -> Self {
        let isEnabled = condition()
        return Self { $0[Test.Trait.Enabled.self] = .init(isEnabled: isEnabled, comment: comment) }
    }

    public static func disabled(_ comment: Test.Text? = nil) -> Self {
        Self { $0[Test.Trait.Enabled.self] = .init(isEnabled: false, comment: comment) }
    }

    public static func bug(_ id: Swift.String, _ comment: Test.Text? = nil) -> Self {
        Self { $0[Test.Trait.Bug.self] = .init(id: id, comment: comment) }
    }

    public static var serialized: Self {
        Self { $0[Test.Trait.Serialized.self] = true }
    }

    public static var exclusive: Self {
        exclusive(group: Test.Trait.Exclusive.globalGroup)
    }

    public static func exclusive(group: Swift.String) -> Self {
        Self { $0[Test.Trait.Exclusive.self] = .init(group: group) }
    }

    public static func timed(
        iterations: Cardinal = 10,
        warmup: Cardinal = 0,
        threshold: Swift.Duration? = nil,
        metric: Test.Benchmark.Metric = .median,
        baselineTolerance: Double? = nil,
        allocations: Test.Benchmark.Allocations = .untracked
    ) -> Self {
        Self {
            $0[Test.Trait.Timed.self] = .init(
                iteration: .init(count: iterations, warmup: warmup),
                evaluation: .init(
                    threshold: threshold,
                    metric: metric,
                    baselineTolerance: baselineTolerance,
                    trackAllocations: allocations == .tracked
                )
            )
        }
    }
}

extension Test.Trait.Collection.Modifier {
    public static func snapshots(configuration: Test.Snapshot.Configuration) -> Self {
        Self(snapshots: configuration)
    }

    public static func snapshots(record recording: Test.Snapshot.Recording) -> Self {
        .snapshots(configuration: .init(recording: recording))
    }
}

extension Test.Trait.Collection.Modifier {

    @available(*, deprecated, message: "iterations: and warmup: are Cardinal")
    @_disfavoredOverload
    public static func timed<Iterations: BinaryInteger, Warmup: BinaryInteger>(
        iterations: Iterations? = Int?.none,
        warmup: Warmup? = Int?.none,
        threshold: Swift.Duration? = nil,
        metric: Test.Benchmark.Metric = .median,
        trackAllocations: Bool = false,
        baselineTolerance: Double? = nil
    ) -> Self {
        timed(
            iterations: iterations.map { Cardinal(UInt(clamping: $0)) } ?? 10,
            warmup: warmup.map { Cardinal(UInt(clamping: $0)) } ?? 0,
            threshold: threshold,
            metric: metric,
            baselineTolerance: baselineTolerance,
            allocations: trackAllocations ? .tracked : .untracked
        )
    }
}
