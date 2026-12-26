public import Test
public import Test_Runner_Dependency

extension Test.Trait {
    @frozen public struct Snapshot {
        public let configuration: Test.Snapshot.Configuration

        public init(configuration: Test.Snapshot.Configuration) {
            self.configuration = configuration
        }

    }
}

extension Test.Trait.Snapshot: Swift.Equatable {}
extension Test.Trait.Snapshot: Swift.Hashable {}
