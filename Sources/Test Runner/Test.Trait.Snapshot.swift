public import Test
public import Test_Runner_Dependency

extension Test.Trait {
    @frozen public struct Snapshot: Sendable {
        public let configuration: Test.Snapshot.Configuration

        public init(configuration: Test.Snapshot.Configuration) {
            self.configuration = configuration
        }

        public init(recording: Test.Snapshot.Recording) {
            self.init(configuration: .init(recording: recording))
        }
    }
}

extension Test.Trait.Snapshot {
    public var recording: Test.Snapshot.Recording {
        configuration.recording
    }
}
