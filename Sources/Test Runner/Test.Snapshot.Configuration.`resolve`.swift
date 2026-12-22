internal import ISO_9899_String
internal import Kernel
import Standard_Library_Extensions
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

        if let env = unsafe Kernel.Environment.get("SWIFT_SNAPSHOT_RECORD"),
            let mode = Test.Snapshot.Recording(rawValue: Swift.String(env.view))
        {
            return mode
        }

        return .missing
    }
}
