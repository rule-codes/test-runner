import Environment
public import Test
public import Test_Runner_Dependency

extension Test.Snapshot.Configuration {
    public static func resolve(
        recording: Test.Snapshot.Recording?
    ) -> Test.Snapshot.Recording {
        if let recording { return recording }

        if let current = Self.current {
            return current.recording
        }

        if let value = Environment.read("SWIFT_SNAPSHOT_RECORD"),
            let mode = Test.Snapshot.Recording(rawValue: value)
        {
            return mode
        }

        return .missing
    }
}
