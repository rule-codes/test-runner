extension Test.Trait {
    @frozen public struct Collection: Sendable {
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

        public init(from traits: [Test.Trait]) {
            self.init()
            for trait in traits {
                switch trait.kind {
                case .timeLimit(let duration):
                    timeLimit = duration

                case .tag(let name):
                    tags.insert(name)

                case .enabled(let flag, let comment):
                    enabled = Enabled(isEnabled: flag, comment: comment)

                case .bug(let id, let comment):
                    bug = Bug(id: id, comment: comment)

                case .serialized:
                    isSerialized = true

                case .exclusive(let group):
                    exclusive = Exclusive(group: group)

                case .timed(let config):
                    timed = config
                }
            }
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
