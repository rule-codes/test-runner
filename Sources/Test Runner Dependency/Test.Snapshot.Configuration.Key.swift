public import Dependency
public import Test

extension Test.Snapshot.Configuration {
    public enum Key: Dependency.Key {
    }
}

extension Test.Snapshot.Configuration.Key {
    public static var liveValue: Test.Snapshot.Configuration? { nil }
}
