public import Dependency
public import Test

extension Test.Expectation.Collector {
    @frozen public enum Key: Dependency.Key {
    }
}

extension Test.Expectation.Collector.Key {
    public static var liveValue: Test.Expectation.Collector? { nil }
    public static var testValue: Test.Expectation.Collector? { nil }
}
