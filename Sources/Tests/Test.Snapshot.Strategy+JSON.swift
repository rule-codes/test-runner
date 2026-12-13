public import JSON
public import Test

extension Test.Snapshot.Strategy where Value: JSON.Coded & Sendable, Format == String {
    public static var json: Self {
        Test.Snapshot.Strategy(
            pathExtension: "json",
            diffing: Test.Snapshot.Diffing.lines,
            snapshot: { value in
                Self.tree(value).serialize(layout: .indented, keys: .sorted)
            }
        )
    }

    public static func json(layout: JSON.Layout = .indented, keys: JSON.Order = .sorted) -> Self {
        Test.Snapshot.Strategy(
            pathExtension: "json",
            diffing: Test.Snapshot.Diffing.lines,
            snapshot: { value in
                Self.tree(value).serialize(layout: layout, keys: keys)
            }
        )
    }
}

extension Test.Snapshot.Strategy where Value == JSON, Format == String {
    public static var json: Self {
        Test.Snapshot.Strategy(
            pathExtension: "json",
            diffing: Test.Snapshot.Diffing.lines,
            snapshot: { json in
                json.serialize(layout: .indented, keys: .sorted)
            }
        )
    }

    public static func json(layout: JSON.Layout = .indented, keys: JSON.Order = .sorted) -> Self {
        Test.Snapshot.Strategy(
            pathExtension: "json",
            diffing: Test.Snapshot.Diffing.lines,
            snapshot: { json in
                json.serialize(layout: layout, keys: keys)
            }
        )
    }
}
