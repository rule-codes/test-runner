public import Dependency
public import Test

extension Test.Snapshot.Configuration {
    @frozen public enum Key: Dependency.Key {
    }
}

extension Test.Snapshot.Configuration.Key {
    public static var liveValue: Test.Snapshot.Configuration? { nil }
    public static var testValue: Test.Snapshot.Configuration? { nil }
}
