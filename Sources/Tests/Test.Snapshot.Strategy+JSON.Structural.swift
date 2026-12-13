public import JSON
public import Test

extension Test.Snapshot.Strategy where Value: JSON.Coded & Sendable, Format == Swift.String {
    public static var structural: Self {
        structural()
    }

    public static func structural(
        layout: JSON.Layout = .indented,
        keys: JSON.Order = .sorted
    ) -> Self {
        Test.Snapshot.Strategy(
            pathExtension: "json",
            diffing: .json,
            snapshot: { value in
                Self.tree(value).serialize(layout: layout, keys: keys)
            }
        )
    }
}

extension Test.Snapshot.Strategy where Value == JSON, Format == Swift.String {
    public static var structural: Self {
        structural()
    }

    public static func structural(
        layout: JSON.Layout = .indented,
        keys: JSON.Order = .sorted
    ) -> Self {
        Test.Snapshot.Strategy(
            pathExtension: "json",
            diffing: .json,
            snapshot: { json in
                json.serialize(layout: layout, keys: keys)
            }
        )
    }
}

extension Test.Snapshot.Strategy where Value: JSON.Coded & Sendable, Format == Swift.String {
    static func tree(_ value: Value) -> JSON {
        do throws(JSON.Error) {
            return try value.value()
        } catch {
            preconditionFailure("\(Value.self).coder wrote text that is not JSON: \(error)")
        }
    }
}
