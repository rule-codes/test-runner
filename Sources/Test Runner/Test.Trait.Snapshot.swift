public import Test
public import Test_Runner_Dependency

extension Test.Trait {
    @frozen public struct Snapshot: Sendable {
        public let configuration: Test.Snapshot.Configuration

        public init(configuration: Test.Snapshot.Configuration) {
            self.configuration = configuration
        }

    }
}
