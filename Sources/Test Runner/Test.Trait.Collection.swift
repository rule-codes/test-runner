extension Test.Trait {
    @frozen public struct Collection {
        public var timeLimit: Swift.Duration?

        private var storedTags: Test.Trait.Tags?

        public var enabled: Test.Trait.Enabled?

        public var bug: Test.Trait.Bug?

        public var isSerialized: Bool

        public var exclusive: Test.Trait.Exclusive?

        public var timed: Test.Benchmark.Configuration?

        public var snapshot: Test.Trait.Snapshot?

        public init() {
            self.isSerialized = false
        }

        public init(modifiers: [Modifier]) {
            self.init()
            for modifier in modifiers {
                modifier.apply(to: &self)
            }
        }
    }
}

extension Test.Trait.Collection {
    public var tags: Test.Trait.Tags {
        get { storedTags ?? .init() }
        set { storedTags = newValue }
    }
}

extension Test.Trait.Collection: Swift.Equatable {}
extension Test.Trait.Collection: Swift.Hashable {}
