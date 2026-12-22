public import Dependency
public import Test

extension Test.Snapshot.Counter {
    @frozen public enum Key: Dependency.Key {
    }
}

extension Test.Snapshot.Counter.Key {
    public typealias Value = Test.Snapshot.Counter
    public static var liveValue: Value { Value() }
    public static var testValue: Value { Value() }
}
