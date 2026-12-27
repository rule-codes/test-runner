public import JSON
public import Snapshot

extension Snapshot.Strategy where Input: JSON.Coded & Sendable, Output == Swift.String {
    public static var json: Self {
        json()
    }

    public static func json(layout: JSON.Layout = .indented, keys: JSON.Order = .sorted) -> Self {
        Self(
            suffix: "json",
            representation: .text,
            comparison: .lines,
            capture: { (value: Input) throws(Snapshot.Error) -> Swift.String in
                try Self.tree(value).serialize(layout: layout, keys: keys)
            }
        )
    }
}

extension Snapshot.Strategy where Input: JSON.Coded & Sendable, Output == Swift.String {
    public static var structural: Self {
        structural()
    }

    public static func structural(
        layout: JSON.Layout = .indented,
        keys: JSON.Order = .sorted
    ) -> Self {
        Self(
            suffix: "json",
            representation: .text,
            comparison: .json,
            capture: { (value: Input) throws(Snapshot.Error) -> Swift.String in
                try Self.tree(value).serialize(layout: layout, keys: keys)
            }
        )
    }
}

extension Snapshot.Strategy where Input: JSON.Coded & Sendable, Output == Swift.String {
    static func tree(_ value: Input) throws(Snapshot.Error) -> JSON {
        do throws(JSON.Error) {
            return try value.value()
        } catch {
            throw Snapshot.Error("\(Input.self) could not be written as JSON: \(error)")
        }
    }
}
